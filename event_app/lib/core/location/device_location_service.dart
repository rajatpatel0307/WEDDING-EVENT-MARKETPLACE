import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class DeviceCity {
  const DeviceCity({
    required this.city,
    required this.region,
    required this.country,
    this.countryCode = '',
  });
  final String city, region, country, countryCode;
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
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 25),
        ),
      );
      final places = await Geocoding(locale: const Locale('en'))
          .placemarkFromCoordinates(position.latitude, position.longitude)
          .timeout(const Duration(seconds: 15));
      for (final place in places) {
        final city = place.locality?.trim() ?? '';
        if (city.isNotEmpty) {
          return DeviceCity(
            city: city,
            region: place.administrativeArea?.trim() ?? '',
            country: place.country?.trim() ?? '',
            countryCode: place.isoCountryCode?.trim() ?? '',
          );
        }
      }
      throw const DeviceLocationException(
        DeviceLocationIssue.unavailable,
        'We could not identify your city. Please choose it below.',
      );
    } on DeviceLocationException {
      rethrow;
    } on TimeoutException {
      throw const DeviceLocationException(
        DeviceLocationIssue.unavailable,
        'Finding your city took too long. Try again or choose it below.',
      );
    } catch (_) {
      throw const DeviceLocationException(
        DeviceLocationIssue.unavailable,
        'We could not find your city. Try again or choose it below.',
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
