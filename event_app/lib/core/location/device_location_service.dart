import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class DeviceCity {
  const DeviceCity({
    required this.city,
    required this.region,
    required this.country,
    this.countryCode = '',
    this.district = '',
  });

  static Future<DeviceCity> fromPlacemarks(Iterable<Placemark> places) async {
    DeviceCity? locality;
    Placemark? postalAddress;
    for (final place in places) {
      final city = place.locality?.trim() ?? '';
      final area = place.subAdministrativeArea?.trim() ?? '';
      final district = area.toLowerCase().endsWith(' division') ? '' : area;
      if (postalAddress == null && _indiaPin(place) != null) {
        postalAddress = place;
      }
      if (district.isEmpty && city.isEmpty) continue;
      final location = DeviceCity(
        city: city,
        district: district,
        region: place.administrativeArea?.trim() ?? '',
        country: place.country?.trim() ?? '',
        countryCode: place.isoCountryCode?.trim() ?? '',
      );
      if (district.isNotEmpty) return location;
      locality ??= location;
    }
    if (postalAddress != null) {
      final district = await _districtForPin(_indiaPin(postalAddress)!);
      if (district != null) {
        return DeviceCity(
          city: postalAddress.locality?.trim() ?? '',
          district: district,
          region: postalAddress.administrativeArea?.trim() ?? '',
          country: postalAddress.country?.trim() ?? '',
          countryCode: 'IN',
        );
      }
    }
    if (locality != null) return locality;
    throw const DeviceLocationException(
      DeviceLocationIssue.unavailable,
      'We could not identify your district or city. Please choose a city below.',
    );
  }

  static String? _indiaPin(Placemark place) {
    if (place.isoCountryCode?.toUpperCase() != 'IN' &&
        place.country?.toLowerCase() != 'india') {
      return null;
    }
    final pin = place.postalCode?.trim() ?? '';
    if (RegExp(r'^[1-9]\d{5}$').hasMatch(pin)) return pin;
    return RegExp(r'\b[1-9]\d{5}\b').firstMatch(place.street ?? '')?.group(0);
  }

  // indiapins 1.1.0, limited to PIN codes with one district.
  static Future<String?> _districtForPin(String pin) async {
    final data = await rootBundle.loadString('assets/location/india_districts.json');
    final districts = jsonDecode(data) as Map<String, dynamic>;
    return districts[pin] as String?;
  }

  final String city, district, region, country, countryCode;
  String get locationName => district.isNotEmpty ? district : city;
}

enum DeviceLocationIssue {
  denied,
  deniedForever,
  servicesDisabled,
  unavailable,
}

class DeviceLocationException implements Exception {
  const DeviceLocationException(this.issue, this.message);
  final DeviceLocationIssue issue;
  final String message;
  @override
  String toString() => message;
}

abstract class DeviceLocationService {
  Future<DeviceCity> currentCity({bool requestPermission = true});
  Future<bool> openSettings({bool locationServices = false});
}

class NativeDeviceLocationService implements DeviceLocationService {
  Future<Position> _currentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 25),
        ),
      );
    } on TimeoutException {
      // A recent fix can still identify the district when a new fix times out.
      final recent = await Geolocator.getLastKnownPosition().timeout(
        const Duration(seconds: 3),
      );
      if (recent != null) {
        final age = DateTime.now().difference(recent.timestamp);
        if (!age.isNegative && age <= const Duration(minutes: 5)) {
          return recent;
        }
      }
      throw const DeviceLocationException(
        DeviceLocationIssue.unavailable,
        'Your phone could not get a recent location. Try again or choose a city below.',
      );
    }
  }

  @override
  Future<DeviceCity> currentCity({bool requestPermission = true}) async {
    if (kIsWeb ||
        ![
          TargetPlatform.android,
          TargetPlatform.iOS,
          TargetPlatform.macOS,
        ].contains(defaultTargetPlatform)) {
      throw const DeviceLocationException(
        DeviceLocationIssue.unavailable,
        'Choose your city from the list on this device.',
      );
    }
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const DeviceLocationException(
          DeviceLocationIssue.deniedForever,
          'Allow location in app settings, or choose your city below.',
        );
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        throw const DeviceLocationException(
          DeviceLocationIssue.denied,
          'Location access was not allowed. You can choose your city below.',
        );
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const DeviceLocationException(
          DeviceLocationIssue.servicesDisabled,
          'Turn on device location, or choose your city below.',
        );
      }
      // A single foreground fix is enough to choose a city. Coordinates are
      // neither retained nor sent to the marketplace API.
      final position = await _currentPosition();
      final places = await Geocoding(locale: const Locale('en'))
          .placemarkFromCoordinates(position.latitude, position.longitude)
          .timeout(const Duration(seconds: 15));
      return await DeviceCity.fromPlacemarks(places);
    } on DeviceLocationException {
      rethrow;
    } on TimeoutException {
      throw const DeviceLocationException(
        DeviceLocationIssue.unavailable,
        'Looking up your district took too long. Try again or choose a city below.',
      );
    } catch (_) {
      throw const DeviceLocationException(
        DeviceLocationIssue.unavailable,
        'We could not find your district. Try again or choose a city below.',
      );
    }
  }

  @override
  Future<bool> openSettings({bool locationServices = false}) async {
    try {
      return locationServices
          ? await Geolocator.openLocationSettings()
          : await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }
}
