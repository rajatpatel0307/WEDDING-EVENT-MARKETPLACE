import '../../../core/utils/request_cancellation.dart';
import '../marketplace.dart';
import 'marketplace_api_service.dart';

class ApiMarketplaceRepository implements MarketplaceRepository {
  const ApiMarketplaceRepository(this.api);
  final MarketplaceApiService api;
  @override
  Future<MarketplaceCatalog> catalog(RequestCancellation token) =>
      api.catalog(token);
  @override
  Future<List<MarketplaceLocation>> locations(RequestCancellation token) =>
      api.locations(token);
  @override
  Future<DiscoveryPage> discover(
    Map<String, Object?> query,
    RequestCancellation token,
  ) => api.discover(query, token);
  @override
  Future<ServiceDetails> service(String id, RequestCancellation token) =>
      api.service(id, token);
  @override
  Future<VendorDetails> vendor(String id, RequestCancellation token) =>
      api.vendor(id, token);
  @override
  Future<VendorReviews> vendorReviews(String id, RequestCancellation token) =>
      api.vendorReviews(id, token);
  @override
  Future<List<AvailabilityDay>> availability(
    String id,
    String from,
    RequestCancellation token,
  ) => api.availability(id, from, token);
  @override
  Future<String> packageService(String id, RequestCancellation token) =>
      api.packageService(id, token);
}
