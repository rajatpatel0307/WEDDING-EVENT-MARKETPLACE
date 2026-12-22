import '../../../core/errors/api_exception.dart';
import '../../../core/network/graphql_client.dart';
import '../../../core/utils/request_cancellation.dart';
import '../../marketplace/marketplace.dart';
import '../../marketplace/marketplace_data.dart';
import '../domain/repositories/home_repository.dart';

class GraphqlHomeRepository implements HomeRepository {
  const GraphqlHomeRepository(this.client);
  final GraphqlApiClient client;

  @override
  Future<HomeCollections> collections(
    String city,
    RequestCancellation cancellation,
  ) async {
    final data = await client.query(
      r'''
      query MobileHome($city: String) {
        popularServices { id name description icon image }
        featuredVendors(city: $city, limit: 20) { id name description category image location startingPrice pricingType rating reviewCount verified featured capacity vendorId vendorName }
        featuredVenues(city: $city, limit: 20) { id name description category image location startingPrice pricingType rating reviewCount verified featured capacity vendorId vendorName }
        featuredPackages(city: $city, limit: 20) { id name description image location price vendorName items }
        testimonials { id customerName location rating review weddingDate }
        activeOffers(city: $city) { id name description discountType discountValue endDate }
      }
    ''',
      variables: {'city': city.isEmpty ? null : city},
      cancellation: cancellation,
    );
    try {
      List<MarketplaceListing> parse(String key, String type) =>
          MarketplaceMapper.list(
            data[key],
            (j) => MarketplaceMapper.graphqlListing(j, type),
          );
      return HomeCollections(
        vendors: parse('featuredVendors', 'Vendor'),
        venues: parse('featuredVenues', 'Service'),
        packages: parse('featuredPackages', 'Package'),
        categories: MarketplaceMapper.list(
          data['popularServices'] ?? [],
          MarketplaceMapper.category,
        ),
        stories: MarketplaceMapper.list(
          data['testimonials'] ?? [],
          (j) => CustomerStory(
            id: j['id'] as String,
            customerName: j['customerName'] as String,
            rating: j['rating'] as int,
            review: j['review'] as String,
            weddingDate: j['weddingDate'] as String,
            location: j['location'] as String?,
          ),
        ),
        offers: MarketplaceMapper.list(
          data['activeOffers'] ?? [],
          (j) => PublicOffer(
            id: j['id'] as String,
            name: j['name'] as String,
            description: j['description'] as String?,
            discountType: j['discountType'] as String,
            discountValue: MarketplaceMapper.number(j['discountValue'])!,
            endDate: j['endDate'] as String,
          ),
        ),
      );
    } catch (_) {
      throw const ApiException(
        ApiErrorKind.invalidResponse,
        'Featured collections returned an unexpected data format.',
      );
    }
  }
}
