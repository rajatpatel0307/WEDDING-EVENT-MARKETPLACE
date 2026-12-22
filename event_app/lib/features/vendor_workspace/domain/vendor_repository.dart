import 'dart:typed_data';

import '../../../core/utils/request_cancellation.dart';
import 'vendor_models.dart';

enum VendorArea { workspace, media }

abstract interface class VendorRepository {
  Future<Uint8List> mediaBytes(String id, RequestCancellation cancel);
  Future<Object?> read(
    String path, {
    Map<String, Object?>? query,
    RequestCancellation? cancel,
    VendorArea area = VendorArea.workspace,
  });
  Future<Map<String, dynamic>> write(
    String path,
    String method,
    Map<String, Object?> body, {
    VendorArea area = VendorArea.workspace,
    RequestCancellation? cancel,
    void Function(double)? progress,
  });
  Future<void> uploadDocument(
    String type,
    String number,
    Uint8List bytes,
    RequestCancellation cancel,
    void Function(double) progress,
  );
  Future<VendorAccess> access(RequestCancellation cancel);
  Future<VendorVerification> verification(RequestCancellation cancel);
  Future<VendorDashboard> dashboard(
    Map<String, Object?> query,
    RequestCancellation cancel,
  );
  Future<VendorEarnings> earnings(RequestCancellation cancel);
}
