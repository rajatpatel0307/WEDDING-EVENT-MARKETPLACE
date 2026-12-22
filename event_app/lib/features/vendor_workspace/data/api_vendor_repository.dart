import 'dart:convert';
import 'dart:typed_data';

import '../../../core/network/customer_api_client.dart';
import '../../../core/utils/request_cancellation.dart';
import '../domain/vendor_repository.dart';
import '../domain/vendor_models.dart';

class ApiVendorRepository implements VendorRepository {
  ApiVendorRepository(this.client);
  final CustomerApiClient client;
  @override
  Future<Uint8List> mediaBytes(String id, RequestCancellation cancel) =>
      client.mediaBytes(id, cancel);
  @override
  Future<Object?> read(
    String path, {
    Map<String, Object?>? query,
    RequestCancellation? cancel,
    VendorArea area = VendorArea.workspace,
  }) => client.request(
    path,
    query: query,
    cancellation: cancel,
    area: area == VendorArea.media ? RestArea.media : RestArea.vendor,
  );
  @override
  Future<Map<String, dynamic>> write(
    String path,
    String method,
    Map<String, Object?> body, {
    VendorArea area = VendorArea.workspace,
    RequestCancellation? cancel,
    void Function(double)? progress,
  }) async => vendorObject(
    await client.request(
      path,
      method: method,
      body: body,
      cancellation: cancel,
      area: area == VendorArea.media ? RestArea.media : RestArea.vendor,
      onSendProgress: (sent, total) {
        if (total > 0) progress?.call(sent / total);
      },
    ),
  );
  @override
  Future<void> uploadDocument(
    String type,
    String number,
    Uint8List bytes,
    RequestCancellation cancel,
    void Function(double) progress,
  ) async {
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw const FormatException('Choose a document under 5 MB.');
    }
    await write(
      '/onboarding/documents',
      'POST',
      {'type': type, 'number': number, 'base64': base64Encode(bytes)},
      cancel: cancel,
      progress: progress,
    );
  }

  @override
  Future<VendorAccess> access(RequestCancellation cancel) async =>
      VendorAccess.fromJson(
        vendorObject(await read('/access-status', cancel: cancel)),
      );
  @override
  Future<VendorVerification> verification(RequestCancellation cancel) async =>
      VendorVerification.fromJson(
        vendorObject(await read('/onboarding', cancel: cancel)),
      );
  @override
  Future<VendorDashboard> dashboard(
    Map<String, Object?> query,
    RequestCancellation cancel,
  ) async => VendorDashboard.fromJson(
    vendorObject(await read('/dashboard', query: query, cancel: cancel)),
  );
  @override
  Future<VendorEarnings> earnings(RequestCancellation cancel) async =>
      VendorEarnings.fromJson(
        vendorObject(await read('/earnings', cancel: cancel)),
      );
}
