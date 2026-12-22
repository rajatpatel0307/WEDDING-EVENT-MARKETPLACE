import 'package:dio/dio.dart';

import '../../../core/utils/request_cancellation.dart';
import 'mappers/marketplace_mapper.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/network/api_client.dart';

import 'package:event_app/features/marketplace/marketplace.dart';

class MarketplaceApiService {
  const MarketplaceApiService(this.client);
  final ApiClient client;
  CancelToken _token(RequestCancellation cancellation) {
    final token = CancelToken();
    cancellation.onCancel(() => token.cancel('Request disposed'));
    return token;
  }

  Future<T> _parse<T>(
    Future<Object?> request,
    T Function(Object?) parser,
  ) async {
    final data = await request;
    try {
      return parser(data);
    } catch (_) {
      throw const ApiException(
        ApiErrorKind.invalidResponse,
        'The marketplace returned an unexpected data format.',
      );
    }
  }

  Future<MarketplaceCatalog> catalog(RequestCancellation cancellation) =>
      _parse(
        client.get(ApiEndpoints.catalog, cancelToken: _token(cancellation)),
        (data) => MarketplaceMapper.catalog(data as Map<String, dynamic>),
      );
  Future<List<MarketplaceLocation>> locations(
    RequestCancellation cancellation,
  ) => _parse(
    client.get(ApiEndpoints.locations, cancelToken: _token(cancellation)),
    (data) => MarketplaceMapper.list(data, MarketplaceMapper.location),
  );
  Future<DiscoveryPage> discover(
    Map<String, Object?> query,
    RequestCancellation cancellation,
  ) => _parse(
    client.get(
      ApiEndpoints.discover,
      query: query,
      cancelToken: _token(cancellation),
    ),
    (data) => MarketplaceMapper.discovery(data as Map<String, dynamic>),
  );
  Future<ServiceDetails> service(String id, RequestCancellation cancellation) =>
      _parse(
        client.get(
          ApiEndpoints.service(id),
          cancelToken: _token(cancellation),
          retrySafe: false,
        ),
        (data) => MarketplaceMapper.service(data as Map<String, dynamic>),
      );
  Future<VendorDetails> vendor(String id, RequestCancellation cancellation) =>
      _parse(
        client.get(ApiEndpoints.vendor(id), cancelToken: _token(cancellation)),
        (data) => MarketplaceMapper.vendor(data as Map<String, dynamic>),
      );
  Future<VendorReviews> vendorReviews(
    String id,
    RequestCancellation cancellation,
  ) => _parse(
    Future.wait([
      client.get(
        ApiEndpoints.vendorReviews(id),
        query: {'page': 1, 'pageSize': VendorReviews.limit},
        cancelToken: _token(cancellation),
      ),
      client.get(
        ApiEndpoints.vendorRatingSummary(id),
        cancelToken: _token(cancellation),
      ),
    ]),
    (data) {
      final responses = data as List<Object?>;
      return MarketplaceMapper.vendorReviews(
        MarketplaceMapper.object(responses[0]),
        MarketplaceMapper.object(responses[1]),
      );
    },
  );
  Future<List<AvailabilityDay>> availability(
    String id,
    String from,
    RequestCancellation cancellation,
  ) => _parse(
    client.get(
      ApiEndpoints.availability(id),
      query: {'from': from},
      cancelToken: _token(cancellation),
    ),
    (data) => MarketplaceMapper.list(
      (data as Map<String, dynamic>)['days'],
      MarketplaceMapper.availability,
    ),
  );
  Future<String> packageService(String id, RequestCancellation cancellation) =>
      _parse(
        client.get(ApiEndpoints.package(id), cancelToken: _token(cancellation)),
        (data) => (data as Map<String, dynamic>)['serviceId'] as String,
      );
}
