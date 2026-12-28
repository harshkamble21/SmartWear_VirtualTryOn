import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:virtual_try_on_ai/core/config/cloudinary_config.dart';
import 'package:virtual_try_on_ai/features/try_on/services/try_on_image_compressor.dart';

final cloudinaryServiceProvider = Provider<CloudinaryService>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return CloudinaryService(
    cloudName: CloudinaryConfig.cloudName,
    uploadPreset: CloudinaryConfig.productUploadPreset,
    maxUploadBytes: CloudinaryConfig.maxProductUploadBytes,
    client: client,
  );
});

final tryOnCloudinaryServiceProvider = Provider<CloudinaryService>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return CloudinaryService(
    cloudName: CloudinaryConfig.cloudName,
    uploadPreset: CloudinaryConfig.tryOnUploadPreset,
    maxUploadBytes: CloudinaryConfig.maxTryOnUploadBytes,
    client: client,
  );
});

class CloudinaryUploadException implements Exception {
  const CloudinaryUploadException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CloudinaryUploadResult {
  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
  });

  final String secureUrl;
  final String publicId;
}

class CloudinaryService {
  CloudinaryService({
    required this.cloudName,
    required this.uploadPreset,
    required this.maxUploadBytes,
    required this.client,
  });

  final String cloudName;
  final String uploadPreset;
  final int maxUploadBytes;
  final http.Client client;

  Future<CloudinaryUploadResult> uploadProductImage({
    required XFile file,
    required void Function(double progress) onProgress,
  }) async {
    if (cloudName.trim().isEmpty || uploadPreset.trim().isEmpty) {
      throw const CloudinaryUploadException(
        'Cloudinary cloud name or unsigned upload preset is not configured.',
      );
    }

    try {
      final originalLength = await file.length();
      if (originalLength == 0) {
        throw const CloudinaryUploadException('The selected image is empty.');
      }
      if (originalLength > CloudinaryConfig.maxOriginalBytes) {
        throw const CloudinaryUploadException(
          'The selected image is larger than 30 MB.',
        );
      }

      final compressed = compressTryOnImage(await file.readAsBytes());
      if (compressed.bytes.length > maxUploadBytes) {
        throw const CloudinaryUploadException(
          'The resized image exceeds this Cloudinary preset’s upload limit.',
        );
      }

      return await uploadJpegBytes(
        bytes: compressed.bytes,
        filename: 'smartwear-product.jpg',
        onProgress: onProgress,
      );
    } on CloudinaryUploadException {
      rethrow;
    } on TimeoutException {
      throw const CloudinaryUploadException(
        'Cloudinary upload timed out. Check the connection and retry.',
      );
    } on http.ClientException {
      throw const CloudinaryUploadException(
        'Could not reach Cloudinary. Check the internet connection and upload preset.',
      );
    } on FormatException {
      throw const CloudinaryUploadException(
        'The selected file is not a supported image.',
      );
    }
  }

  Future<CloudinaryUploadResult> uploadJpegBytes({
    required List<int> bytes,
    required String filename,
    required void Function(double progress) onProgress,
  }) async {
    if (cloudName.trim().isEmpty || uploadPreset.trim().isEmpty) {
      throw const CloudinaryUploadException(
        'Cloudinary cloud name or unsigned upload preset is not configured.',
      );
    }
    if (bytes.isEmpty) {
      throw const CloudinaryUploadException('The selected image is empty.');
    }
    if (bytes.length > maxUploadBytes) {
      throw const CloudinaryUploadException(
        'The resized image exceeds this Cloudinary preset’s upload limit.',
      );
    }
    try {
      final uri = Uri.https(
        'api.cloudinary.com',
        '/v1_1/$cloudName/image/upload',
      );
      final request = _ProgressMultipartRequest(uri, onProgress: onProgress)
        ..fields['upload_preset'] = uploadPreset
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: filename,
            contentType: http.MediaType('image', 'jpeg'),
          ),
        );
      final response = await client
          .send(request)
          .timeout(const Duration(minutes: 2));
      final responseBody = await response.stream.bytesToString().timeout(
        const Duration(seconds: 30),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CloudinaryUploadException(
          _cloudinaryError(responseBody, response.statusCode),
        );
      }

      final decoded = jsonDecode(responseBody);
      if (decoded is! Map<String, dynamic>) {
        throw const CloudinaryUploadException(
          'Cloudinary returned an invalid upload response.',
        );
      }
      final secureUrl = decoded['secure_url'];
      final responsePublicId = decoded['public_id'];
      final parsedUrl = secureUrl is String ? Uri.tryParse(secureUrl) : null;
      if (parsedUrl == null ||
          parsedUrl.scheme != 'https' ||
          parsedUrl.host.isEmpty ||
          responsePublicId is! String ||
          responsePublicId.isEmpty) {
        throw const CloudinaryUploadException(
          'Cloudinary response did not contain a valid HTTPS image URL and asset ID.',
        );
      }
      onProgress(1);
      return CloudinaryUploadResult(
        secureUrl: parsedUrl.toString(),
        publicId: responsePublicId,
      );
    } on CloudinaryUploadException {
      rethrow;
    } on TimeoutException {
      throw const CloudinaryUploadException(
        'Cloudinary upload timed out. Check the connection and retry.',
      );
    } on http.ClientException {
      throw const CloudinaryUploadException(
        'Could not reach Cloudinary. Check the internet connection and upload preset.',
      );
    } on FormatException {
      throw const CloudinaryUploadException(
        'The selected file is not a supported image or Cloudinary response was invalid.',
      );
    }
  }

  String _cloudinaryError(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic> && error['message'] is String) {
          return 'Cloudinary rejected the upload (HTTP $statusCode): ${error['message']}';
        }
      }
    } on FormatException {
      return 'Cloudinary upload failed (HTTP $statusCode).';
    }
    return 'Cloudinary upload failed (HTTP $statusCode).';
  }
}

class _ProgressMultipartRequest extends http.MultipartRequest {
  _ProgressMultipartRequest(Uri url, {required this.onProgress})
    : super('POST', url);

  final void Function(double progress) onProgress;

  @override
  http.ByteStream finalize() {
    final body = super.finalize();
    final length = contentLength;
    var sent = 0;
    return http.ByteStream(
      body.transform(
        StreamTransformer<List<int>, List<int>>.fromHandlers(
          handleData: (chunk, sink) {
            sent += chunk.length;
            onProgress(length == 0 ? 0 : sent / length);
            sink.add(chunk);
          },
        ),
      ),
    );
  }
}
