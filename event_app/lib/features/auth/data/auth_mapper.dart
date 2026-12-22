import '../auth.dart';

abstract final class AuthMapper {
  static AuthUser user(Map<String, dynamic> j) {
    final v = j['vendor'];
    return AuthUser(
      id: j['id'] as String,
      firstName: j['firstName'] as String,
      lastName: j['lastName'] as String?,
      email: j['email'] as String,
      phone: j['phone'] as String?,
      profilePhotoUrl: j['profilePhotoUrl'] as String?,
      role: j['role'] as String,
      accountStatus: j['accountStatus'] as String,
      wishlistCount: j['wishlistCount'] as int?,
      unreadNotificationCount: j['unreadNotificationCount'] as int?,
      unreadMessageCount: j['unreadMessageCount'] as int?,
      vendor: v == null
          ? null
          : VendorIdentity(
              id: (v as Map<String, dynamic>)['id'] as String,
              businessName: v['businessName'] as String,
              active: v['active'] as bool,
              verificationStatus: v['verificationStatus'] as String,
              rejectionReason: v['rejectionReason'] as String?,
            ),
    );
  }

  static AuthResult result(Map<String, dynamic> j) {
    if (j['success'] != true) {
      throw const FormatException('Invalid authentication result.');
    }
    return AuthResult(
      message: j['message'] as String,
      user: j['user'] == null ? null : user(j['user'] as Map<String, dynamic>),
      resetToken: j['resetToken'] as String?,
    );
  }

  static Map<String, Object?> registration(RegistrationInput input) => {
    'firstName': input.firstName.trim(),
    'lastName': input.lastName.trim(),
    'email': input.email.trim().toLowerCase(),
    'phone': input.phone.trim(),
    'password': input.password,
    'confirmPassword': input.confirmPassword,
    'terms': input.terms,
    'privacy': input.privacy,
    if (input.termsVersionId != null) 'termsVersionId': input.termsVersionId,
    if (input.privacyVersionId != null)
      'privacyVersionId': input.privacyVersionId,
    if (input.profilePhotoToken?.isNotEmpty ?? false)
      'profilePhotoToken': input.profilePhotoToken,
  };
}
