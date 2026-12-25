String safeDestination(String? value) {
  final uri = Uri.tryParse(value ?? '');
  if (uri == null ||
      uri.hasAuthority ||
      uri.hasScheme ||
      !uri.path.startsWith('/') ||
      uri.path.startsWith('//') ||
      ['/splash', '/onboarding', '/sign-in'].contains(uri.path) ||
      uri.path.startsWith('/auth/')) {
    return '/home';
  }
  return uri.toString();
}

bool requiresVendor(String path) =>
    path == '/vendor' || path.startsWith('/vendor/');
bool vendorAllowsUnapproved(String path) => const [
  '/vendor/profile',
  '/vendor/verification',
  '/vendor/onboarding',
  '/vendor/settings',
  '/vendor/account',
  '/vendor/terms',
  '/vendor/privacy',
  '/vendor/forgot-password',
  '/vendor/verify-reset-otp',
  '/vendor/reset-password',
].contains(path);

bool requiresSession(String path) =>
    const [
      '/wishlist',
      '/notifications',
      '/planning',
      '/vendor',
      '/bookings',
      '/chat',
      '/account',
      '/customer',
      '/events',
      '/cart',
      '/checkout',
      '/addresses',
      '/orders',
      '/payments',
      '/pay',
      '/refunds',
    ].any((prefix) => path == prefix || path.startsWith('$prefix/')) ||
    RegExp(r'^/services/[^/]+/(book|buy)$').hasMatch(path);

bool requiresCustomer(String path) =>
    const [
      '/customer',
      '/events',
      '/cart',
      '/checkout',
      '/addresses',
      '/orders',
      '/bookings',
      '/wishlist',
      '/planning',
      '/payments',
      '/pay',
      '/refunds',
      '/chat',
      '/notifications',
    ].any((prefix) => path == prefix || path.startsWith('$prefix/')) ||
    RegExp(r'^/services/[^/]+/(book|buy)$').hasMatch(path);
