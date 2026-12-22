import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../marketplace.dart';

class SelectedLocation extends Notifier<MarketplaceLocation?> {
  int revision = 0;
  @override
  MarketplaceLocation? build() => null;
  void select(MarketplaceLocation? value) {
    revision++;
    state = value;
  }
}

final selectedLocationProvider =
    NotifierProvider<SelectedLocation, MarketplaceLocation?>(
      SelectedLocation.new,
    );
