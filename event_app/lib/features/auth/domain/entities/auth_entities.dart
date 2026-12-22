class VendorIdentity {
  const VendorIdentity({
    required this.id,
    required this.businessName,
    required this.active,
    required this.verificationStatus,
    this.rejectionReason,
  });
  final String id, businessName, verificationStatus;
  final bool active;
  final String? rejectionReason;
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.firstName,
    required this.email,
    required this.role,
    required this.accountStatus,
    this.lastName,
    this.phone,
    this.profilePhotoUrl,
    this.vendor,
    this.wishlistCount,
    this.unreadNotificationCount,
    this.unreadMessageCount,
  });
  final String id, firstName, email, role, accountStatus;
  final String? lastName, phone, profilePhotoUrl;
  final VendorIdentity? vendor;
  final int? wishlistCount, unreadNotificationCount, unreadMessageCount;
}

class AuthResult {
  const AuthResult({required this.message, this.user, this.resetToken});
  final String message;
  final AuthUser? user;
  final String? resetToken;
}

class RegistrationInput {
  const RegistrationInput({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.password,
    required this.confirmPassword,
    required this.terms,
    required this.privacy,
    this.vendor = false,
    this.termsVersionId,
    this.privacyVersionId,
    this.profilePhotoToken,
  });
  final String firstName, lastName, email, phone, password, confirmPassword;
  final bool terms, privacy, vendor;
  final String? termsVersionId, privacyVersionId, profilePhotoToken;
}

class LegalVersion {
  const LegalVersion({
    required this.id,
    required this.type,
    required this.version,
    required this.required,
  });
  final String id, type;
  final int version;
  final bool required;
}

class LegalSection {
  const LegalSection({
    required this.id,
    required this.title,
    required this.body,
  });
  final String id, title, body;
}

class LegalDocument {
  const LegalDocument({
    required this.id,
    required this.title,
    required this.version,
    required this.introduction,
    required this.sections,
  });
  final String id, title, introduction;
  final int version;
  final List<LegalSection> sections;
}

class ProfilePhotoUpload {
  const ProfilePhotoUpload({required this.token, required this.url});
  final String token, url;
}

class AuthFailure implements Exception {
  const AuthFailure(this.code, this.message);
  final String code, message;
  @override
  String toString() => message;
}
