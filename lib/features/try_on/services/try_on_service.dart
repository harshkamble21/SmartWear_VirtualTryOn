import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:virtual_try_on_ai/core/config/cloudinary_config.dart';
import 'package:virtual_try_on_ai/core/services/cloudinary_service.dart';
import 'package:virtual_try_on_ai/features/try_on/services/person_image_validation.dart';
import 'package:virtual_try_on_ai/features/try_on/services/try_on_image_compressor.dart';

final tryOnServiceProvider = Provider<TryOnService>((ref) {
  return TryOnService(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
    cloudinary: ref.watch(tryOnCloudinaryServiceProvider),
  );
});

class TryOnServiceException implements Exception {
  const TryOnServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TryOnJobRecord {
  const TryOnJobRecord({
    required this.id,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String status;
  final DateTime? createdAt;
}

class TryOnHistoryJobRecord {
  const TryOnHistoryJobRecord({
    required this.id,
    required this.status,
    this.createdAt,
    this.garmentUrl,
    this.garmentPublicId,
    this.garmentName,
    this.resultUrl,
  });

  final String id;
  final String status;
  final DateTime? createdAt;
  final String? garmentUrl;
  final String? garmentPublicId;
  final String? garmentName;
  final String? resultUrl;
}

class TryOnService {
  TryOnService({
    required this.auth,
    required this.firestore,
    required this.cloudinary,
  });

  static const _metadataTimeout = Duration(seconds: 30);
  static const _uploadTimeout = Duration(minutes: 2);
  static const _maxResultBytes = CloudinaryConfig.tryOnResultMaxBytes;

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final CloudinaryService cloudinary;
  final Map<String, Uint8List> _resultCache = {};

  Future<User> ensureSignedIn() async {
    try {
      final current = auth.currentUser;
      if (current != null) return current;
      final credential = await auth.signInAnonymously().timeout(
        _metadataTimeout,
      );
      final user = credential.user;
      if (user == null) {
        throw const TryOnServiceException(
          'Try-on sign-in is unavailable right now. Please try again later.',
        );
      }
      return user;
    } on FirebaseAuthException catch (error) {
      throw TryOnServiceException(_authErrorMessage(error));
    } on TimeoutException {
      throw const TryOnServiceException(
        'Sign-in timed out. Check your internet connection and try again.',
      );
    }
  }

  Future<String> submit({
    required XFile person,
    required String garmentUrl,
    required String garmentPublicId,
    required String category,
    required String garmentPhotoType,
    required int steps,
    required void Function(double progress) onProgress,
    String? personUrl,
    String? faceCheckId,
  }) async {
    _validateTryOnAsset(garmentUrl, garmentPublicId);
    final personImage = personUrl == null ? await _compress(person) : null;
    final user = await ensureSignedIn();
    final job = firestore.collection('tryon_jobs').doc();

    try {
      CloudinaryUploadResult? personUpload;
      if (personUrl == null) {
        personUpload = await cloudinary.uploadJpegBytes(
          bytes: personImage!,
          filename: 'tryon_${job.id}_person.jpg',
          onProgress: (progress) => onProgress(progress * 0.9),
        );
      }
      final resolvedPersonUrl = personUrl ?? personUpload!.secureUrl;
      var resolvedPersonPublicId = personUpload?.publicId ?? '';
      if (personUpload == null) {
        final segments = Uri.parse(resolvedPersonUrl).pathSegments.toList();
        if (segments.length >= 5 &&
            segments[0] == CloudinaryConfig.cloudName &&
            segments[1] == 'image' &&
            segments[2] == 'upload') {
          var assetSegments = segments.skip(3).toList();
          if (assetSegments.isNotEmpty &&
              RegExp(r'^v[0-9]+$').hasMatch(assetSegments.first)) {
            assetSegments = assetSegments.skip(1).toList();
          }
          if (assetSegments.isNotEmpty && assetSegments.last.endsWith('.jpg')) {
            assetSegments[assetSegments.length - 1] = assetSegments.last
                .substring(0, assetSegments.last.length - 4);
            resolvedPersonPublicId = assetSegments.join('/');
          }
        }
      }
      _validateTryOnAsset(resolvedPersonUrl, resolvedPersonPublicId);
      onProgress(0.95);

      final fields = <String, Object>{
        'uid': user.uid,
        'status': 'pending',
        'person_url': resolvedPersonUrl,
        'person_public_id': resolvedPersonPublicId,
        'garment_url': garmentUrl,
        'garment_public_id': garmentPublicId,
        'category': category,
        'garment_photo_type': garmentPhotoType,
        'num_timesteps': steps,
        'guidance_scale': 1.5,
        'seed': 42,
        'segmentation_free': true,
        'created_at': FieldValue.serverTimestamp(),
        if (faceCheckId != null) 'face_check_id': faceCheckId,
      };
      try {
        await job.set(fields).timeout(_metadataTimeout);
      } on TimeoutException {
        final confirmed = await _confirmCreatedJob(job);
        if (!confirmed) {
          throw const TryOnServiceException(
            'Submission timed out. Check your connection before trying again.',
          );
        }
      }
      onProgress(1);
      return job.id;
    } on FirebaseException catch (error) {
      throw TryOnServiceException(_firebaseErrorMessage(error));
    } on CloudinaryUploadException catch (error) {
      throw TryOnServiceException(error.message);
    } on TimeoutException {
      throw const TryOnServiceException(
        'Uploading took too long. Check your connection and try again.',
      );
    } on FileSystemException {
      throw const TryOnServiceException(
        'Could not read the selected photo. Please choose it again.',
      );
    } on FormatException {
      throw const TryOnServiceException(
        'This photo could not be processed. Try another image.',
      );
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watch(String jobId) {
    return firestore.collection('tryon_jobs').doc(jobId).snapshots();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> refreshJob(String jobId) {
    return firestore
        .collection('tryon_jobs')
        .doc(jobId)
        .get(const GetOptions(source: Source.server))
        .timeout(_metadataTimeout);
  }

  Future<List<TryOnJobRecord>> listMyJobs() async {
    final user = await ensureSignedIn();
    final snapshot = await firestore
        .collection('tryon_jobs')
        .where('uid', isEqualTo: user.uid)
        .get(const GetOptions(source: Source.server))
        .timeout(_metadataTimeout);
    final jobs = snapshot.docs.map((document) {
      final data = document.data();
      final createdAt = data['created_at'];
      return TryOnJobRecord(
        id: document.id,
        status: data['status'] is String ? data['status'] as String : 'unknown',
        createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
      );
    }).toList();
    jobs.sort((a, b) {
      final aDate = a.createdAt;
      final bDate = b.createdAt;
      if (aDate == null) return bDate == null ? 0 : 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });
    return jobs;
  }

  Future<List<TryOnHistoryJobRecord>> listMyJobsForHistory() async {
    final user = await ensureSignedIn();
    final snapshot = await firestore
        .collection('tryon_jobs')
        .where('uid', isEqualTo: user.uid)
        .get(const GetOptions(source: Source.server))
        .timeout(_metadataTimeout);
    final jobs = snapshot.docs.map((document) {
      final data = document.data();
      final createdAt = data['created_at'];
      return TryOnHistoryJobRecord(
        id: document.id,
        status: data['status'] is String ? data['status'] as String : 'unknown',
        createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
        garmentUrl: data['garment_url'] is String
            ? data['garment_url'] as String
            : null,
        garmentPublicId: data['garment_public_id'] is String
            ? data['garment_public_id'] as String
            : null,
        garmentName: data['garment_name'] is String
            ? data['garment_name'] as String
            : null,
        resultUrl: data['result_url'] is String
            ? data['result_url'] as String
            : null,
      );
    }).toList();
    jobs.sort((a, b) {
      final aDate = a.createdAt;
      final bDate = b.createdAt;
      if (aDate == null) return bDate == null ? 0 : 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });
    return jobs;
  }

  Future<void> deleteJob(String jobId) async {
    if (jobId.isEmpty) {
      throw const TryOnServiceException('Try-on job ID is missing.');
    }
    await ensureSignedIn();
    try {
      await firestore
          .collection('tryon_jobs')
          .doc(jobId)
          .delete()
          .timeout(_metadataTimeout);
    } on FirebaseException catch (error) {
      throw TryOnServiceException(
        error.code == 'permission-denied'
            ? 'You do not have permission to delete this try-on.'
            : 'Could not delete this try-on (${error.code}).',
      );
    } on TimeoutException {
      throw const TryOnServiceException(
        'Deleting this try-on timed out. Check your connection and try again.',
      );
    }
  }

  Future<Uint8List> fetchResult({
    required String resultUrl,
    required String resultPublicId,
  }) async {
    if (!_isValidCloudinaryAsset(resultUrl, resultPublicId)) {
      throw const TryOnServiceException(
        'This result is unavailable. Reconnect or try again.',
      );
    }
    final cached = _resultCache[resultUrl];
    if (cached != null) return cached;

    try {
      final request = http.Request('GET', Uri.parse(resultUrl))
        ..followRedirects = false;
      final response = await cloudinary.client
          .send(request)
          .timeout(_uploadTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw TryOnServiceException(
          'Could not load your result. Please try again.',
        );
      }
      final contentType = response.headers['content-type']?.split(';').first;
      if (contentType != 'image/jpeg') {
        throw const TryOnServiceException(
          'Your result could not be displayed. Please try again.',
        );
      }
      final declaredLength = int.tryParse(
        response.headers['content-length'] ?? '',
      );
      if (declaredLength != null && declaredLength > _maxResultBytes) {
        throw const TryOnServiceException(
          'Your result is too large to display. Please try again.',
        );
      }
      final bytes = BytesBuilder(copy: false);
      var received = 0;
      await for (final chunk in response.stream.timeout(_uploadTimeout)) {
        received += chunk.length;
        if (received > _maxResultBytes) {
          throw const TryOnServiceException(
            'Your result is too large to display. Please try again.',
          );
        }
        bytes.add(chunk);
      }
      final imageBytes = bytes.takeBytes();
      if (imageBytes.isEmpty) {
        throw const TryOnServiceException(
          'Your result is not available yet. Please try again.',
        );
      }
      _resultCache[resultUrl] = imageBytes;
      return imageBytes;
    } on TryOnServiceException {
      rethrow;
    } on http.ClientException {
      throw const TryOnServiceException(
        'Could not load your result. Check your connection and try again.',
      );
    } on TimeoutException {
      throw const TryOnServiceException(
        'Loading your result took too long. Check your connection and try again.',
      );
    }
  }

  Future<Uint8List> _compress(XFile file) async {
    try {
      final validationError = validatePersonImage(
        fileName: file.name.isEmpty ? file.path : file.name,
        fileSizeBytes: await file.length(),
      );
      if (validationError != null) {
        throw TryOnServiceException(validationError);
      }
      final compressed = compressTryOnImage(await file.readAsBytes());
      if (compressed.bytes.length > CloudinaryConfig.maxTryOnUploadBytes) {
        throw const TryOnServiceException(
          'A selected image is still larger than 8 MB after compression.',
        );
      }
      return compressed.bytes;
    } on FileSystemException catch (error) {
      throw TryOnServiceException(
        'Could not read a selected image: ${error.message}',
      );
    } on FormatException catch (error) {
      throw TryOnServiceException(error.message);
    }
  }

  Future<bool> _confirmCreatedJob(
    DocumentReference<Map<String, dynamic>> job,
  ) async {
    try {
      final snapshot = await job.get().timeout(_metadataTimeout);
      return snapshot.exists && snapshot.data()?['status'] == 'pending';
    } on FirebaseException {
      return false;
    } on TimeoutException {
      return false;
    }
  }

  void _validateTryOnAsset(String url, String publicId) {
    if (!_isValidCloudinaryAsset(url, publicId)) {
      throw const TryOnServiceException(
        'Cloudinary accepted the photo, but returned an invalid asset URL. '
        'Check the cloud name and upload response.',
      );
    }
  }

  bool _isValidCloudinaryAsset(String url, String publicId) {
    final publicIdSegments = publicId.split('/');
    if (publicId.length > 255 ||
        publicIdSegments.isEmpty ||
        publicIdSegments.any(
          (segment) =>
              segment.isEmpty || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(segment),
        )) {
      return false;
    }
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'res.cloudinary.com' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort ||
        uri.query.isNotEmpty ||
        uri.fragment.isNotEmpty) {
      return false;
    }
    final segments = uri.pathSegments;
    if (segments.length < 5 ||
        segments[0] != CloudinaryConfig.cloudName ||
        segments[1] != 'image' ||
        segments[2] != 'upload') {
      return false;
    }
    var assetSegments = segments.skip(3).toList();
    if (assetSegments.isNotEmpty &&
        RegExp(r'^v[0-9]+$').hasMatch(assetSegments.first)) {
      assetSegments = assetSegments.skip(1).toList();
    }
    if (assetSegments.length != publicIdSegments.length) return false;
    for (var index = 0; index < publicIdSegments.length; index++) {
      final expectedSegment = index == publicIdSegments.length - 1
          ? '${publicIdSegments[index]}.jpg'
          : publicIdSegments[index];
      if (assetSegments[index] != expectedSegment) return false;
    }
    return true;
  }

  String _authErrorMessage(FirebaseAuthException error) {
    return switch (error.code) {
      'operation-not-allowed' =>
        'Try-on services are unavailable right now. Please try again later.',
      'network-request-failed' =>
        'Could not connect. Check your internet connection and try again.',
      _ => 'Sign-in could not be completed. Please try again.',
    };
  }

  String _firebaseErrorMessage(FirebaseException error) {
    return switch (error.code) {
      'permission-denied' =>
        'Firestore rejected this try-on job. Publish the latest Firestore rules, '
            'then retry.',
      'unauthorized' ||
      'unauthenticated' => 'Your session expired. Please try again.',
      _ => 'We could not complete your try-on. Check your connection and try again.',
    };
  }
}
