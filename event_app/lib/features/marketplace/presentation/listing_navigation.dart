import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:event_app/features/marketplace/marketplace.dart';

void openListing(BuildContext context, MarketplaceListing listing) {
  if (listing.isVendor) {
    context.push('/vendors/${Uri.encodeComponent(listing.id)}');
  } else if (listing.isPackage && listing.serviceId == null) {
    context.push('/packages/${Uri.encodeComponent(listing.id)}');
  } else {
    context.push(
      '/services/${Uri.encodeComponent(listing.serviceId ?? listing.id)}',
    );
  }
}
