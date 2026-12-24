import 'dart:typed_data';

import '../../../../core/utils/request_cancellation.dart';
import '../entities/auth_entities.dart';

abstract interface class AuthRepository {
  Future<AuthUser?> restore(RequestCancellation cancellation);
  Future<AuthUser?> refresh();
  Future<AuthResult> login(
    String identifier,
    String password,
    RequestCancellation cancellation,
  );
  Future<AuthResult> register(
    RegistrationInput input,
    RequestCancellation cancellation,
  );
  Future<AuthResult> verifyEmail(
    String email,
    String code,
    RequestCancellation cancellation,
  );
  Future<AuthResult> resendEmail(
    String email,
    RequestCancellation cancellation,
  );
  Future<AuthResult> forgotPassword(
    String identifier,
    RequestCancellation cancellation,
  );
  Future<AuthResult> verifyReset(
    String identifier,
    String code,
    RequestCancellation cancellation,
  );
  Future<AuthResult> resetPassword(
    String token,
    String password,
    String confirmation,
    RequestCancellation cancellation,
  );
  Future<void> logout();
  Future<AuthResult> updateProfile({
    required String expectedUserId,
    required String firstName,
    required String lastName,
    String? profilePhotoToken,
    required RequestCancellation cancellation,
  });
  Future<List<LegalVersion>> legalVersions(RequestCancellation cancellation);
  Future<LegalDocument> legalDocument(
    String type,
    RequestCancellation cancellation,
  );
  Future<ProfilePhotoUpload> uploadPhoto(
    String email,
    Uint8List bytes,
    RequestCancellation cancellation,
  );
}
