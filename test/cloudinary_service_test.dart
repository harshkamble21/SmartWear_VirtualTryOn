import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as image;
import 'package:image_picker/image_picker.dart';
import 'package:virtual_try_on_ai/core/config/cloudinary_config.dart';
import 'package:virtual_try_on_ai/core/services/cloudinary_service.dart';

XFile _jpegFile() {
  final bytes = image.encodeJpg(image.Image(width: 24, height: 24));
  return XFile.fromData(bytes, name: 'product.jpg', mimeType: 'image/jpeg');
}

CloudinaryService _service(http.Client client) => CloudinaryService(
  cloudName: CloudinaryConfig.cloudName,
  uploadPreset: CloudinaryConfig.productUploadPreset,
  maxUploadBytes: 10 * 1024 * 1024,
  client: client,
);

void main() {
  test('uploads through the unsigned preset and requires a secure URL', () async {
    var progress = 0.0;
    final client = MockClient.streaming((request, bodyStream) async {
      expect(request.url.host, 'api.cloudinary.com');
      expect(
        request.url.path,
        '/v1_1/${CloudinaryConfig.cloudName}/image/upload',
      );
      expect(request.method, 'POST');
      final body = String.fromCharCodes(await bodyStream.toBytes());
      expect(
        body,
        contains(
          'name="upload_preset"\r\n\r\n${CloudinaryConfig.productUploadPreset}\r\n',
        ),
      );
      expect(body, contains('image/jpeg'));
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'secure_url':
                  'https://res.cloudinary.com/${CloudinaryConfig.cloudName}/image/upload/item.jpg',
              'public_id': 'smartwear/products/item',
            }),
          ),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);

    final result = await _service(client).uploadProductImage(
      file: _jpegFile(),
      onProgress: (value) {
        progress = value;
      },
    );

    expect(result.secureUrl, startsWith('https://'));
    expect(result.publicId, 'smartwear/products/item');
    expect(progress, 1);
  });

  test('try-on upload sends the preset without overriding the public ID', () async {
    final client = MockClient.streaming((request, bodyStream) async {
      expect(request.url.host, 'api.cloudinary.com');
      expect(
        request.url.path,
        '/v1_1/${CloudinaryConfig.cloudName}/image/upload',
      );
      final body = String.fromCharCodes(await bodyStream.toBytes());
      expect(
        body,
        contains(
          'name="upload_preset"\r\n\r\n${CloudinaryConfig.productUploadPreset}\r\n',
        ),
      );
      expect(body, isNot(contains('name="public_id"')));
      expect(body, contains('tryon_job123_person.jpg'));
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'secure_url':
                  'https://res.cloudinary.com/${CloudinaryConfig.cloudName}/image/upload/v123/randomTryOnId.jpg',
              'public_id': 'randomTryOnId',
            }),
          ),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);
    final service = CloudinaryService(
      cloudName: CloudinaryConfig.cloudName,
      uploadPreset: CloudinaryConfig.tryOnUploadPreset,
      maxUploadBytes: 8 * 1024 * 1024,
      client: client,
    );

    final result = await service.uploadJpegBytes(
      bytes: image.encodeJpg(image.Image(width: 16, height: 16)),
      filename: 'tryon_job123_person.jpg',
      onProgress: (_) {},
    );

    expect(result.publicId, 'randomTryOnId');
  });

  test('product preset is the configured preset for every Flutter upload', () {
    expect(CloudinaryConfig.cloudName, 'swffcbyf');
    expect(CloudinaryConfig.productUploadPreset, 'smartwear_products');
    expect(
      CloudinaryConfig.tryOnUploadPreset,
      CloudinaryConfig.productUploadPreset,
    );
  });

  test('surfaces Cloudinary upload failures without returning a URL', () async {
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode({
          'error': {'message': 'Upload preset is disabled'},
        }),
        400,
        headers: {'content-type': 'application/json'},
      ),
    );
    addTearDown(client.close);

    await expectLater(
      _service(client)
          .uploadProductImage(file: _jpegFile(), onProgress: (_) {}),
      throwsA(
        isA<CloudinaryUploadException>().having(
          (error) => error.message,
          'message',
          allOf(contains('HTTP 400'), contains('Upload preset is disabled')),
        ),
      ),
    );
  });

  test(
    'rejects a successful response without a valid HTTPS secure URL',
    () async {
      final client = MockClient(
        (request) async => http.Response(
          jsonEncode({
            'secure_url': 'http://res.cloudinary.com/test/image.jpg',
            'public_id': 'smartwear/products/item',
          }),
          200,
        ),
      );
      addTearDown(client.close);

      await expectLater(
        _service(client)
            .uploadProductImage(file: _jpegFile(), onProgress: (_) {}),
        throwsA(isA<CloudinaryUploadException>()),
      );
    },
  );
}
