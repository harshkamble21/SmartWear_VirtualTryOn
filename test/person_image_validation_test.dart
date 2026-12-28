import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_try_on_ai/features/try_on/services/person_image_validation.dart';

void main() {
  group('validatePersonImage', () {
    test('accepts a supported image under the size limit', () {
      expect(
        validatePersonImage(fileName: 'person.JPG', fileSizeBytes: 1024),
        isNull,
      );
    });

    test('rejects unsupported file types', () {
      expect(
        validatePersonImage(fileName: 'person.gif', fileSizeBytes: 1024),
        'Choose a JPG, PNG, or WebP image.',
      );
    });

    test('rejects empty files', () {
      expect(
        validatePersonImage(fileName: 'person.png', fileSizeBytes: 0),
        'This image is empty. Choose another photo.',
      );
    });

    test('rejects files above the upload size limit', () {
      expect(
        validatePersonImage(
          fileName: 'person.png',
          fileSizeBytes: maxPersonImageBytes + 1,
        ),
        'Choose an image that is 15 MB or smaller.',
      );
    });
  });
}
