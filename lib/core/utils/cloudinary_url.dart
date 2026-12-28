/// Generates an optimized display URL for Cloudinary images.
///
/// Inserts format, quality, and width transforms after `/upload/` only
/// when the hostname is `res.cloudinary.com`.
/// Non-Cloudinary or malformed URLs are returned unchanged.
String buildOptimizedCloudinaryUrl(String url, {int? width}) {
  if (url.trim().isEmpty) return url;
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.host != 'res.cloudinary.com') {
    return url;
  }

  const uploadSegment = '/upload/';
  final uploadIndex = url.indexOf(uploadSegment);
  if (uploadIndex == -1) {
    return url;
  }

  final transform = width != null && width > 0
      ? 'f_auto,q_auto,w_$width'
      : 'f_auto,q_auto';

  final afterUpload = url.substring(uploadIndex + uploadSegment.length);
  if (afterUpload.startsWith('$transform/')) {
    return url;
  }

  final beforeUpload = url.substring(0, uploadIndex + uploadSegment.length);
  return '$beforeUpload$transform/$afterUpload';
}
