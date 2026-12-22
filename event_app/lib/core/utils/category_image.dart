/// Category photos are delivered only by the configured Cloudinary uploads.
String? categoryImageUrl(String? value) {
  if (value == null || value.contains('\\')) return null;
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.host != 'res.cloudinary.com' ||
      uri.userInfo.isNotEmpty ||
      (uri.hasPort && uri.port != (uri.scheme == 'https' ? 443 : 80))) {
    return null;
  }
  return uri.replace(scheme: 'https', port: 443).toString();
}
