import '../../../../core/utils/request_cancellation.dart';
import '../entities/marketplace_entities.dart';

abstract interface class MarketplaceRepository {
  Future<MarketplaceCatalog> catalog(RequestCancellation cancellation);
  Future<List<MarketplaceLocation>> locations(RequestCancellation cancellation);
  Future<DiscoveryPage> discover(
    Map<String, Object?> query,
    RequestCancellation cancellation,
  );
  Future<ServiceDetails> service(String id, RequestCancellation cancellation);
  Future<VendorDetails> vendor(String id, RequestCancellation cancellation);
  Future<VendorReviews> vendorReviews(
    String id,
    RequestCancellation cancellation,
  );
  Future<List<AvailabilityDay>> availability(
    String id,
    String from,
    RequestCancellation cancellation,
  );
  Future<String> packageService(String id, RequestCancellation cancellation);
}
