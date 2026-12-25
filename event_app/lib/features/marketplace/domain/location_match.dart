import 'entities/marketplace_entities.dart';

String _normalized(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

String _cityName(String value) {
  final normalized = _normalized(
    value.trim().replaceFirst(RegExp(r'\s+district$', caseSensitive: false), ''),
  );
  return const {
        'bangalore': 'bengaluru',
        'bombay': 'mumbai',
        'gurgaon': 'gurugram',
        'calcutta': 'kolkata',
        'madras': 'chennai',
        'newdelhi': 'delhi',
        'raebareilly': 'raebareli',
        'raibareli': 'raebareli',
        'raibareilly': 'raebareli',
      }[normalized] ??
      normalized;
}

String _countryName(String value) {
  final normalized = _normalized(value);
  return const {'in': 'india', 'ind': 'india'}[normalized] ?? normalized;
}

String _regionName(String value) {
  final normalized = _normalized(value);
  return const {
        'nctofdelhi': 'delhi',
        'nationalcapitalterritoryofdelhi': 'delhi',
        'orissa': 'odisha',
        'pondicherry': 'puducherry',
      }[normalized] ??
      normalized;
}

/// Only return a real marketplace ID, never invent one for a detected city.
/// Reject ambiguous city names rather than silently filtering another region.
MarketplaceLocation? matchDeviceCity(
  List<MarketplaceLocation> locations, {
  required String city,
  required String region,
  required String country,
  String countryCode = '',
}) {
  final name = _cityName(city);
  if (name.isEmpty) return null;
  final countries = [
    country,
    countryCode,
  ].map(_countryName).where((value) => value.isNotEmpty).toSet();
  if (countries.isEmpty) return null;
  var matches = locations.where(
    (location) =>
        _cityName(location.city) == name &&
        countries.contains(_countryName(location.country)),
  );
  if (region.isNotEmpty) {
    matches = matches.where(
      (location) => _regionName(location.state) == _regionName(region),
    );
  }
  final candidates = matches.toList();
  return candidates.length == 1 ? candidates.single : null;
}
