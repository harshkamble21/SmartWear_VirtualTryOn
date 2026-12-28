import 'dart:typed_data';

import 'package:image/image.dart' as image;

const maxTryOnImageDimension = 768;

class CompressedTryOnImage {
  const CompressedTryOnImage({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;
}

CompressedTryOnImage compressTryOnImage(Uint8List sourceBytes) {
  if (sourceBytes.isEmpty) {
    throw const FormatException('Selected image is empty.');
  }
  final decoded = image.decodeImage(sourceBytes);
  if (decoded == null) {
    throw const FormatException('Selected file is not a supported image.');
  }

  final oriented = image.bakeOrientation(decoded);
  final longestSide = oriented.width > oriented.height
      ? oriented.width
      : oriented.height;
  final resized = longestSide > maxTryOnImageDimension
      ? image.copyResize(
          oriented,
          width: oriented.width >= oriented.height
              ? maxTryOnImageDimension
              : null,
          height: oriented.height > oriented.width
              ? maxTryOnImageDimension
              : null,
          interpolation: image.Interpolation.average,
        )
      : oriented;
  return CompressedTryOnImage(
    bytes: Uint8List.fromList(image.encodeJpg(resized, quality: 85)),
    width: resized.width,
    height: resized.height,
  );
}
