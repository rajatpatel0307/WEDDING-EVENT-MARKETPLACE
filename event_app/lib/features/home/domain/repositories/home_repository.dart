import '../../../../core/utils/request_cancellation.dart';
import '../../../marketplace/marketplace.dart';

abstract interface class HomeRepository {
  Future<HomeCollections> collections(
    String city,
    RequestCancellation cancellation,
  );
}
