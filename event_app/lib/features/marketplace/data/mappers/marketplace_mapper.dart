import '../../domain/entities/marketplace_entities.dart';

/// Maps the source-verified REST and GraphQL projections into domain snapshots.
/// Invalid required fields fail at the boundary instead of inventing data.
abstract final class MarketplaceMapper {
  static Map<String, dynamic> object(Object? value) =>
      value as Map<String, dynamic>;
  static String id(Object? value) =>
      value is String && value.isNotEmpty || value is num
      ? value.toString()
      : throw const FormatException('Missing record identifier.');
  static double? number(Object? value) {
    if (value == null) return null;
    final parsed = value is num
        ? value.toDouble()
        : double.parse(value as String);
    if (!parsed.isFinite) throw const FormatException('Invalid numeric value.');
    return parsed;
  }

  static int count(Object? value) => number(value)?.toInt() ?? 0;
  static List<T> list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) => List.unmodifiable((value as List).map((e) => parse(object(e))));

  static MarketplaceCategory category(Map<String, dynamic> j) =>
      MarketplaceCategory(
        id: id(j['id']),
        name: j['name'] as String,
        categoryId: j['categoryId'] == null ? null : id(j['categoryId']),
        image: j['image'] as String?,
        description: j['description'] as String?,
      );
  static MarketplaceLocation location(Map<String, dynamic> j) =>
      MarketplaceLocation(
        id: id(j['id']),
        city: j['city'] as String,
        state: j['state'] as String,
        country: j['country'] as String,
      );
  static MarketplaceCatalog catalog(Map<String, dynamic> j) =>
      MarketplaceCatalog(
        categories: list(j['categories'], category),
        subcategories: list(j['subcategories'], category),
        cities: list(j['cities'], location),
      );
  static MarketplaceListing listing(Map<String, dynamic> j) =>
      MarketplaceListing(
        id: id(j['id']),
        name: j['name'] as String,
        type: j['type'] as String? ?? 'Service',
        serviceId: j['serviceId'] == null ? null : id(j['serviceId']),
        vendorId: j['vendorId'] == null ? null : id(j['vendorId']),
        vendor: j['vendor'] as String?,
        description: j['description'] as String?,
        category: j['category'] as String?,
        city: j['city'] as String?,
        image: j['image'] as String?,
        price: number(j['price']),
        coverImage: j['cover'] as String?,
        verificationStatus: j['verificationStatus'] as String?,
        serviceCount: j['serviceCount'] == null
            ? null
            : count(j['serviceCount']),
        startingPrice: number(j['startingPrice']),
        pricingType: j['pricingType'] as String?,
        rating: number(j['rating']),
        reviews: count(j['reviews']),
        hasReviewSummary: j['reviews'] != null,
        verified: j['verified'] as bool? ?? false,
        featured: j['featured'] as bool? ?? false,
        capacity: number(j['capacity'])?.toInt(),
        inclusions: List<String>.unmodifiable(
          (j['items'] as List?)?.cast<String>() ?? const [],
        ),
        sellingPrice: number(j['sellingPrice']),
        bookingPrice: number(j['bookingPrice']),
        offerType: j['offerType'] as String?,
        offer: offer(j['offer']),
        savedTargetId:
            (j['packageId'] ?? j['savedServiceId'] ?? j['vendorId']) as String?,
        sellEnabled: j['sellEnabled'] == true || j['sellEnabled'] == 1,
        bookEnabled: j['bookEnabled'] == true || j['bookEnabled'] == 1,
        bookingAccessApproved: j['bookingAccessStatus'] == 'Approved',
        available: j['available'] != false && j['available'] != 0,
      );
  static MarketplaceListing graphqlListing(
    Map<String, dynamic> j,
    String type,
  ) => listing({
    ...j,
    'type': type,
    'city': j['location'],
    'vendor': j['vendorName'],
    'reviews': j['reviewCount'],
  });
  static DiscoveryPage discovery(Map<String, dynamic> j) {
    final page = j['page'] as int, pageSize = j['pageSize'] as int;
    final total = count(j['total']);
    if (page < 1 || pageSize < 1 || total < 0) {
      throw const FormatException('Invalid discovery pagination.');
    }
    return DiscoveryPage(
      rows: list(j['rows'], listing),
      total: total,
      page: page,
      pageSize: pageSize,
    );
  }

  static MarketplaceReview review(Map<String, dynamic> j) => MarketplaceReview(
    id: id(j['id']),
    customer: j['customer'] as String,
    rating: number(j['rating']),
    title: j['title'] as String?,
    text: j['text'] as String?,
    verified: j['verified'] as bool? ?? false,
  );
  static ServiceDetails service(Map<String, dynamic> j) => ServiceDetails(
    locationMode: (j['coverage'] as Map?)?['mode'] as String? ?? '',
    businessLocations: list(
      j['businessLocations'] ?? [],
      (r) => ServiceBusinessLocation(
        id: id(r['id']),
        name: r['name'] as String? ?? '',
        address: [
          r['address'],
          r['city'],
          r['state'],
        ].whereType<String>().join(', '),
      ),
    ),
    cancellation: (j['policies'] as Map?)?['cancellation'] as String? ?? '',
    refund: (j['policies'] as Map?)?['refund'] as String? ?? '',
    terms: (j['policies'] as Map?)?['terms'] as String? ?? '',
    service: listing(object(j['service'])),
    items: list(
      j['items'],
      (j) => ServiceItem(
        id: id(j['id']),
        name: j['name'] as String,
        description: j['description'] as String?,
        price: number(j['price']),
        included: j['included'] as bool? ?? false,
      ),
    ),
    packages: list(
      j['packages'],
      (j) => ServicePackage(
        id: id(j['id']),
        name: j['name'] as String,
        description: j['description'] as String?,
        price: number(j['price']),
        inclusions: list(
          j['inclusions'] ?? [],
          (j) => PackageInclusion(
            name: j['name'] as String,
            description: j['description'] as String?,
            quantity: number(j['quantity']),
            unit: j['unit'] as String?,
          ),
        ),
      ),
    ),
    gallery: list(
      j['gallery'],
      (j) => GalleryImage(id: id(j['id']), url: j['url'] as String),
    ),
    reviews: list(j['reviews'], review),
  );
  static VendorDetails vendor(Map<String, dynamic> j) => VendorDetails(
    vendor: listing({...object(j['vendor']), 'type': 'Vendor'}),
    services: list(j['services'], listing),
    // Vendor details intentionally project names only, never category IDs.
    categories: list(
      j['categories'],
      (j) => MarketplaceCategory(id: '', name: j['name'] as String),
    ),
    reviews: list(j['reviews'], review),
  );
  static VendorReviews vendorReviews(
    Map<String, dynamic> page,
    Map<String, dynamic> summary,
  ) {
    final total = count(summary['totalReviews']);
    final average = number(summary['averageRating']);
    if (total < 0 ||
        average == null ||
        !average.isFinite ||
        average < 0 ||
        average > 5) {
      throw const FormatException('Invalid vendor rating summary.');
    }
    final distribution = <int, int>{};
    for (final entry in summary['distribution'] as List) {
      final row = object(entry);
      final stars = count(row['rating']);
      final reviews = count(row['count']);
      if (stars < 1 || stars > 5 || reviews < 0) {
        throw const FormatException('Invalid rating distribution.');
      }
      distribution[stars] = reviews;
    }
    return VendorReviews(
      reviews: List.unmodifiable(
        list(page['rows'], review).take(VendorReviews.limit),
      ),
      total: total,
      average: average,
      distribution: Map.unmodifiable(distribution),
    );
  }

  static ServiceOffer? offer(Object? value) {
    if (value == null) return null;
    final j = object(value);
    final sell = j['sell'] == null ? null : object(j['sell']),
        book = j['book'] == null ? null : object(j['book']);
    return ServiceOffer(
      type: j['type'] as String,
      sell: sell == null
          ? null
          : SellingOption(
              available: sell['available'] == true,
              minimum: count(sell['minimum']),
              maximum: number(sell['maximum'])?.toInt(),
              stock: count(sell['stock']),
            ),
      book: book == null
          ? null
          : ReservationOption(
              available: book['available'] == true,
              minimum: count(book['minimum']),
              maximum: count(book['maximum']),
              capacity: count(book['capacity']),
              mode: book['mode'] as String,
              duration: book['duration'] as String,
              startDate: book['startDate'] as String?,
              endDate: book['endDate'] as String?,
              remaining: number(book['remaining'])?.toInt(),
              slots: list(
                book['slots'] ?? [],
                (s) =>
                    ReservationSlot(s['start'] as String, s['end'] as String),
              ),
              instructions: book['instructions'] as String? ?? '',
            ),
    );
  }

  static AvailabilityDay availability(Map<String, dynamic> j) =>
      AvailabilityDay(
        date: j['date'] as String,
        available: j['available'] as bool,
        reason: j['reason'] as String?,
      );
}
