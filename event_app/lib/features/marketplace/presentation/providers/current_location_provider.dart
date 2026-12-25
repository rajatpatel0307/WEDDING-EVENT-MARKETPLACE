import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/location/device_location_service.dart';
import '../../domain/location_match.dart';
import 'location_provider.dart';
import 'marketplace_query_providers.dart';

final deviceLocationServiceProvider = Provider<DeviceLocationService>(
  (_) => NativeDeviceLocationService(),
);

class CurrentLocationController extends Notifier<AsyncValue<void>> {
  bool _attempted = false;
  bool _waitingForSettings = false;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> initialize() async {
    if (_attempted) return;
    _attempted = true;
    if (ref.read(selectedLocationProvider.notifier).revision != 0) return;
    await detect();
  }

  Future<bool> detect({bool requestPermission = true}) async {
    if (state.isLoading) return false;
    _attempted = true;
    final revision = ref.read(selectedLocationProvider.notifier).revision;
    state = const AsyncLoading();
    try {
      final city = await ref
          .read(deviceLocationServiceProvider)
          .currentCity(requestPermission: requestPermission);
      if (!ref.mounted) return false;
      final locations = await ref.read(locationsProvider.future);
      if (!ref.mounted) return false;
      // A selection made while GPS/the API was pending always wins, including
      // explicitly choosing "All locations".
      if (ref.read(selectedLocationProvider.notifier).revision != revision) {
        state = const AsyncData(null);
        return false;
      }
      final match = matchDeviceCity(
        locations,
        city: city.locationName,
        region: city.region,
        country: city.country,
        countryCode: city.countryCode,
      );
      if (match == null) {
        throw DeviceLocationException(
          DeviceLocationIssue.unavailable,
          '${city.locationName} is not available in the marketplace yet. Choose a city below.',
        );
      }
      ref.read(selectedLocationProvider.notifier).select(match);
      state = const AsyncData(null);
      return true;
    } catch (error, stack) {
      if (!ref.mounted) return false;
      if (ref.read(selectedLocationProvider.notifier).revision != revision) {
        state = const AsyncData(null);
        return false;
      }
      state = AsyncError(
        error is DeviceLocationException
            ? error
            : const DeviceLocationException(
                DeviceLocationIssue.unavailable,
                'Cities could not be loaded. Try again when you are connected.',
              ),
        stack,
      );
      return false;
    }
  }

  Future<bool> openSettings() async {
    final error = state.error;
    _waitingForSettings = true;
    final opened = await ref
        .read(deviceLocationServiceProvider)
        .openSettings(
          locationServices:
              error is DeviceLocationException &&
              error.issue == DeviceLocationIssue.servicesDisabled,
        );
    if (!opened) _waitingForSettings = false;
    return opened;
  }

  Future<void> resume() async {
    if (!_waitingForSettings) return;
    _waitingForSettings = false;
    await detect(requestPermission: false);
  }
}

final currentLocationProvider =
    NotifierProvider<CurrentLocationController, AsyncValue<void>>(
      CurrentLocationController.new,
    );
