import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:typed_data';

import '../../../../app/di/providers.dart';
import '../../../../core/utils/request_cancellation.dart';
import '../../auth.dart';

class AuthFormViewModel extends Notifier<AsyncValue<AuthResult?>> {
  AuthFormViewModel(this.form);
  final String form;
  RequestCancellation? _request;
  @override
  AsyncValue<AuthResult?> build() {
    ref.onDispose(() => _request?.cancel());
    return const AsyncData(null);
  }

  Future<AuthResult?> submit(
    Future<AuthResult> Function(AuthRepository, RequestCancellation) action,
  ) async {
    if (state.isLoading) return null;
    _request?.cancel();
    final request = _request = RequestCancellation();
    state = const AsyncLoading();
    try {
      final result = await action(ref.read(authRepositoryProvider), request);
      if (!ref.mounted || request.isCancelled) return null;
      state = AsyncData(result);
      return result;
    } catch (error, stack) {
      if (ref.mounted && !request.isCancelled) state = AsyncError(error, stack);
      return null;
    }
  }
}

final authFormProvider = NotifierProvider.autoDispose
    .family<AuthFormViewModel, AsyncValue<AuthResult?>, String>(
      AuthFormViewModel.new,
    );
final legalVersionsProvider = FutureProvider.autoDispose<List<LegalVersion>>((
  ref,
) {
  final request = RequestCancellation();
  ref.onDispose(request.cancel);
  return ref.watch(authRepositoryProvider).legalVersions(request);
});
final legalDocumentProvider = FutureProvider.autoDispose
    .family<LegalDocument, String>((ref, type) {
      final request = RequestCancellation();
      ref.onDispose(request.cancel);
      return ref.watch(authRepositoryProvider).legalDocument(type, request);
    });

class ProfilePhotoViewModel extends AsyncNotifier<ProfilePhotoUpload?> {
  ProfilePhotoViewModel(this.email);
  final String email;
  RequestCancellation? _request;
  @override
  ProfilePhotoUpload? build() {
    ref.onDispose(() => _request?.cancel());
    return null;
  }

  void reject() => state = AsyncError(
    const AuthFailure(
      'INVALID_IMAGE',
      'Choose a PNG or JPEG photo under 5 MB.',
    ),
    StackTrace.current,
  );
  Future<void> upload(Uint8List bytes) async {
    final png =
        bytes.length >= 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71 &&
        bytes[4] == 13 &&
        bytes[5] == 10 &&
        bytes[6] == 26 &&
        bytes[7] == 10;
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024 || (!png && !jpeg)) {
      reject();
      return;
    }
    if (state.isLoading) return;
    final request = _request = RequestCancellation();
    state = const AsyncLoading();
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .uploadPhoto(email, bytes, request);
      if (ref.mounted && !request.isCancelled) state = AsyncData(result);
    } catch (error, stack) {
      if (ref.mounted && !request.isCancelled) state = AsyncError(error, stack);
    }
  }
}

final profilePhotoProvider = AsyncNotifierProvider.autoDispose
    .family<ProfilePhotoViewModel, ProfilePhotoUpload?, String>(
      ProfilePhotoViewModel.new,
    );
