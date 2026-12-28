import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_try_on_ai/core/utils/cloudinary_url.dart';

void main() {
  group('buildOptimizedCloudinaryUrl', () {
    test('inserts f_auto,q_auto,w_<width> into Cloudinary URL', () {
      const original =
          'https://res.cloudinary.com/swffcbyf/image/upload/v123/smartwear/products/shirt.jpg';
      final optimized = buildOptimizedCloudinaryUrl(original, width: 400);

      expect(
        optimized,
        'https://res.cloudinary.com/swffcbyf/image/upload/f_auto,q_auto,w_400/v123/smartwear/products/shirt.jpg',
      );
    });

    test('defaults to f_auto,q_auto when width is omitted or non-positive', () {
      const original =
          'https://res.cloudinary.com/swffcbyf/image/upload/v123/shirt.jpg';
      expect(
        buildOptimizedCloudinaryUrl(original),
        'https://res.cloudinary.com/swffcbyf/image/upload/f_auto,q_auto/v123/shirt.jpg',
      );
      expect(
        buildOptimizedCloudinaryUrl(original, width: 0),
        'https://res.cloudinary.com/swffcbyf/image/upload/f_auto,q_auto/v123/shirt.jpg',
      );
    });

    test('leaves non-Cloudinary URLs untouched', () {
      const externalUrl = 'https://images.example.com/upload/photo.jpg';
      expect(buildOptimizedCloudinaryUrl(externalUrl, width: 300), externalUrl);
    });

    test('handles empty or malformed URLs safely', () {
      expect(buildOptimizedCloudinaryUrl(''), '');
      expect(buildOptimizedCloudinaryUrl('not a url'), 'not a url');
    });

    test('avoids duplicating transforms if already present', () {
      const alreadyOptimized =
          'https://res.cloudinary.com/swffcbyf/image/upload/f_auto,q_auto,w_400/item.jpg';
      expect(
        buildOptimizedCloudinaryUrl(alreadyOptimized, width: 400),
        alreadyOptimized,
      );
    });
  });
}
