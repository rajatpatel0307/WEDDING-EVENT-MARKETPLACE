abstract final class ApiEndpoints {
  static const marketplace = '/api/marketplace';
  static const catalog = '$marketplace/catalog';
  static const discover = '$marketplace/discover';
  static const locations = '$marketplace/locations';
  static String service(String id) =>
      '$marketplace/services/${Uri.encodeComponent(id)}';
  static String vendor(String id) =>
      '$marketplace/vendors/${Uri.encodeComponent(id)}';
  static String vendorReviews(String id) =>
      '/api/vendors/${Uri.encodeComponent(id)}/reviews';
  static String vendorRatingSummary(String id) =>
      '/api/vendors/${Uri.encodeComponent(id)}/rating-summary';
  static String package(String id) =>
      '$marketplace/packages/${Uri.encodeComponent(id)}';
  static String availability(String id) => '${service(id)}/availability';
}
