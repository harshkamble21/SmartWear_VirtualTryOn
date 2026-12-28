const maxPersonImageBytes = 15 * 1000 * 1000;
const supportedPersonImageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

String? validatePersonImage({
  required String fileName,
  required int fileSizeBytes,
}) {
  final extension = fileName.split('.').last.toLowerCase();
  if (!supportedPersonImageExtensions.contains(extension)) {
    return 'Choose a JPG, PNG, or WebP image.';
  }
  if (fileSizeBytes <= 0) {
    return 'This image is empty. Choose another photo.';
  }
  if (fileSizeBytes > maxPersonImageBytes) {
    return 'Choose an image that is 15 MB or smaller.';
  }
  return null;
}
