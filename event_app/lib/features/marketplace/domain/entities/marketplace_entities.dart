class MarketplaceCategory {
  const MarketplaceCategory({
    required this.id,
    required this.name,
    this.categoryId,
    this.image,
    this.description,
  });
  final String id;
  final String name;
  final String? categoryId;
  final String? image, description;
}

class MarketplaceLocation {
  const MarketplaceLocation({
    required this.id,
    required this.city,
    required this.state,
    required this.country,
  });
  final String id, city, state, country;
  String get label => '$city, $state, $country';
}

class MarketplaceCatalog {
  const MarketplaceCatalog({
    required this.categories,
    required this.subcategories,
    required this.cities,
  });
  final List<MarketplaceCategory> categories, subcategories;
  final List<MarketplaceLocation> cities;
}

class MarketplaceListing {
  const MarketplaceListing({
    required this.id,
    required this.name,
    this.type = 'Service',
    this.serviceId,
    this.vendorId,
    this.vendor,
    this.description,
    this.category,
    this.city,
    this.image,
    this.coverImage,
    this.verificationStatus,
    this.serviceCount,
    this.price,
    this.startingPrice,
    this.pricingType,
    this.rating,
    this.reviews = 0,
    this.hasReviewSummary = true,
    this.verified = false,
    this.featured = false,
    this.capacity,
    this.inclusions = const [],
    this.sellingPrice,
    this.bookingPrice,
    this.offerType,
    this.offer,
    this.savedTargetId,
    this.sellEnabled = false,
    this.bookEnabled = false,
    this.bookingAccessApproved = false,
    this.available = true,
  });
  final String id;
  final String name, type;
  final String? serviceId,
      vendorId,
      vendor,
      description,
      category,
      city,
      image,
      coverImage,
      verificationStatus,
      pricingType,
      offerType;
  final double? price;
  final double? startingPrice;
  final double? rating;
  final double? sellingPrice;
  final double? bookingPrice;
  final int reviews;
  final int? serviceCount;
  final bool hasReviewSummary;
  final bool verified, featured;
  final int? capacity;
  final List<String> inclusions;
  final ServiceOffer? offer;
  final String? savedTargetId;
  final bool sellEnabled, bookEnabled, bookingAccessApproved, available;
  bool get canSell =>
      available &&
      sellEnabled &&
      offer?.type != 'Book' &&
      offer?.sell?.available == true &&
      offer!.sell!.stock >= offer!.sell!.minimum;
  bool get canBook =>
      available &&
      bookEnabled &&
      bookingAccessApproved &&
      (offer == null ||
          (offer!.type != 'Sell' &&
              offer!.book?.available == true &&
              (offer!.book!.remaining == null ||
                  offer!.book!.remaining! >= offer!.book!.minimum)));
  bool get isVendor => type == 'Vendor';
  bool get isPackage => type == 'Package';
  double? get displayPrice => pricingType == 'CustomQuote' && !isPackage
      ? null
      : price ?? startingPrice;
}

class DiscoveryPage {
  const DiscoveryPage({
    required this.rows,
    required this.total,
    required this.page,
    required this.pageSize,
  });
  final List<MarketplaceListing> rows;
  final int total;
  final int page, pageSize;
  bool get hasMore => page * pageSize < total && page < 10000;
}

class GalleryImage {
  const GalleryImage({required this.id, required this.url});
  final String id, url;
}

class PackageInclusion {
  const PackageInclusion({
    required this.name,
    this.description,
    this.quantity,
    this.unit,
  });
  final String name;
  final String? description, unit;
  final double? quantity;
}

class ServicePackage {
  const ServicePackage({
    required this.id,
    required this.name,
    this.description,
    this.price,
    this.inclusions = const [],
  });
  final String id, name;
  final String? description;
  final double? price;
  final List<PackageInclusion> inclusions;
}

class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.name,
    this.description,
    this.price,
    this.included = false,
  });
  final String id, name;
  final String? description;
  final double? price;
  final bool included;
}

class MarketplaceReview {
  const MarketplaceReview({
    required this.id,
    required this.customer,
    required this.rating,
    this.title,
    this.text,
    this.verified = false,
  });
  final String id, customer;
  final double? rating;
  final String? title, text;
  final bool verified;
}

class ServiceDetails {
  const ServiceDetails({
    required this.service,
    required this.items,
    required this.packages,
    required this.gallery,
    required this.reviews,
    this.locationMode = '',
    this.businessLocations = const [],
    this.cancellation = '',
    this.refund = '',
    this.terms = '',
  });
  final MarketplaceListing service;
  final List<ServiceItem> items;
  final List<ServicePackage> packages;
  final List<GalleryImage> gallery;
  final List<MarketplaceReview> reviews;
  final String locationMode, cancellation, refund, terms;
  final List<ServiceBusinessLocation> businessLocations;
}

class ServiceBusinessLocation {
  const ServiceBusinessLocation({
    required this.id,
    required this.name,
    required this.address,
  });
  final String id, name, address;
}

class ServiceOffer {
  const ServiceOffer({required this.type, this.sell, this.book});
  final String type;
  final SellingOption? sell;
  final ReservationOption? book;
}

class SellingOption {
  const SellingOption({
    required this.available,
    required this.minimum,
    required this.stock,
    this.maximum,
  });
  final bool available;
  final int minimum, stock;
  final int? maximum;
}

class ReservationOption {
  const ReservationOption({
    required this.available,
    required this.minimum,
    required this.maximum,
    required this.capacity,
    required this.mode,
    required this.duration,
    this.startDate,
    this.endDate,
    this.remaining,
    this.slots = const [],
    this.instructions = '',
  });
  final bool available;
  final int minimum, maximum, capacity;
  final int? remaining;
  final String mode, duration, instructions;
  final String? startDate, endDate;
  final List<ReservationSlot> slots;
}

class ReservationSlot {
  const ReservationSlot(this.start, this.end);
  final String start, end;
}

class VendorDetails {
  const VendorDetails({
    required this.vendor,
    required this.services,
    required this.categories,
    required this.reviews,
  });
  final MarketplaceListing vendor;
  final List<MarketplaceListing> services;
  final List<MarketplaceCategory> categories;
  final List<MarketplaceReview> reviews;
}

class VendorReviews {
  const VendorReviews({
    required this.reviews,
    required this.total,
    required this.average,
    required this.distribution,
  });
  static const limit = 50;
  final List<MarketplaceReview> reviews;
  final int total;
  final double average;
  final Map<int, int> distribution;
}

class AvailabilityDay {
  const AvailabilityDay({
    required this.date,
    required this.available,
    this.reason,
  });
  final String date;
  final bool available;
  final String? reason;
}

class HomeCollections {
  const HomeCollections({
    required this.vendors,
    required this.venues,
    required this.packages,
    this.categories = const [],
    this.stories = const [],
    this.offers = const [],
  });
  final List<MarketplaceListing> vendors, venues, packages;
  final List<MarketplaceCategory> categories;
  final List<CustomerStory> stories;
  final List<PublicOffer> offers;
}

class CustomerStory {
  const CustomerStory({
    required this.id,
    required this.customerName,
    required this.rating,
    required this.review,
    required this.weddingDate,
    this.location,
  });
  final String id, customerName, review, weddingDate;
  final String? location;
  final int rating;
}

class PublicOffer {
  const PublicOffer({
    required this.id,
    required this.name,
    required this.discountType,
    required this.discountValue,
    required this.endDate,
    this.description,
  });
  final String id, name, discountType, endDate;
  final String? description;
  final double discountValue;
}
