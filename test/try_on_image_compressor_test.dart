import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:virtual_try_on_ai/features/try_on/services/try_on_image_compressor.dart';

void main() {
  test('compresses large images to a JPEG no larger than 768 pixels', () {
    final source = image.Image(width: 1200, height: 900);
    image.fill(source, color: image.ColorRgb8(80, 120, 90));
    final result = compressTryOnImage(image.encodePng(source));
    final decoded = image.decodeJpg(result.bytes);

    expect(decoded, isNotNull);
    expect(result.width, 768);
    expect(result.height, 576);
    expect(result.bytes, isNotEmpty);
  });

  test('preserves dimensions of smaller images while converting to JPEG', () {
    final source = image.Image(width: 320, height: 240);
    final result = compressTryOnImage(image.encodePng(source));

    expect(result.width, 320);
    expect(result.height, 240);
    expect(image.decodeJpg(result.bytes), isNotNull);
  });

  test('rejects empty and malformed image bytes', () {
    expect(() => compressTryOnImage(Uint8List(0)), throwsFormatException);
    expect(
      () => compressTryOnImage(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });
}
