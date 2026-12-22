import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'phase5_providers.dart';
import '../../features/vendor_workspace/vendor_workspace.dart';
import '../../features/vendor_workspace/data/api_vendor_repository.dart';

final vendorRepositoryProvider = Provider<VendorRepository>(
  (ref) => ApiVendorRepository(ref.watch(authenticatedRestProvider)),
);
