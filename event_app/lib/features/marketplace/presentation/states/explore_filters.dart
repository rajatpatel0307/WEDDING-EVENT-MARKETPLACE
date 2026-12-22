class ExploreFilters {
  const ExploreFilters({
    this.query = '',
    this.category = '',
    this.type = 'services',
    this.sort = 'relevance',
    this.rating = 0,
    this.vendor = '',
    this.vendorName = '',
  });
  final String query, category, type, sort, vendor, vendorName;
  final int rating;
  ExploreFilters copyWith({
    String? query,
    String? category,
    String? type,
    String? sort,
    int? rating,
    String? vendor,
    String? vendorName,
  }) => ExploreFilters(
    query: query ?? this.query,
    category: category ?? this.category,
    type: type ?? this.type,
    sort: sort ?? this.sort,
    rating: rating ?? this.rating,
    vendor: vendor ?? this.vendor,
    vendorName: vendorName ?? this.vendorName,
  );
  Map<String, Object?> toQuery({required String city, int page = 1}) => {
    'q': query,
    'type': type,
    if (category.isNotEmpty) 'category': category,
    if (vendor.isNotEmpty) 'vendor': vendor,
    'city': city,
    'sort': sort,
    'rating': rating,
    'page': page,
    'pageSize': 12,
  };
}
