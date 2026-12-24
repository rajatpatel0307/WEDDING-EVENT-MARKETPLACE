import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/graphql_client.dart';
import '../../../core/network/graphql_failure.dart';
import '../../../core/network/native_session_cookies.dart';
import '../../../core/utils/request_cancellation.dart';
import '../auth.dart';
import 'auth_mapper.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this.graphql, this.api, this.sessions);
  final GraphqlApiClient graphql;
  final ApiClient api;
  final NativeSessionCookies sessions;
  Future<AuthUser?>? _refreshing;
  int _epoch = 0;
  CancelToken _token(RequestCancellation cancellation) {
    final token = CancelToken();
    cancellation.onCancel(() => token.cancel());
    return token;
  }

  static const userFields =
      'id firstName lastName email phone profilePhotoUrl role accountStatus vendor { id businessName active verificationStatus rejectionReason }';
  static const inputs = <String, String>{
    'login': 'LoginInput',
    'registerCustomer': 'CustomerInput',
    'registerVendor': 'VendorInput',
    'verifyEmailOtp': 'EmailOtpInput',
    'resendEmailOtp': 'EmailInput',
    'forgotPassword': 'ForgotPasswordInput',
    'verifyResetOtp': 'ResetOtpInput',
    'resetPassword': 'ResetPasswordInput',
    'updateProfile': 'UpdateProfileInput',
  };
  Future<Map<String, dynamic>> _operation(
    String document,
    Map<String, Object?> variables,
    RequestCancellation cancellation,
  ) async {
    try {
      return await graphql.query(
        document,
        variables: variables,
        cancellation: cancellation,
        authOperation: true,
      );
    } on GraphqlFailure catch (error) {
      throw AuthFailure(error.code, error.message);
    }
  }

  Future<AuthResult> _mutate(
    String name,
    Map<String, Object?>? input,
    RequestCancellation cancellation,
  ) async {
    final inputType = inputs[name];
    final fields = name == 'updateProfile'
        ? '$userFields wishlistCount unreadNotificationCount unreadMessageCount'
        : userFields;
    final document =
        'mutation $name ${inputType == null ? '' : '(\$input: $inputType!)'} { $name${inputType == null ? '' : '(input: \$input)'} { success message resetToken user { $fields } } }';
    final data = await _operation(
      document,
      input == null ? {} : {'input': input},
      cancellation,
    );
    try {
      return AuthMapper.result(data[name] as Map<String, dynamic>);
    } catch (_) {
      throw const AuthFailure(
        'INVALID_RESPONSE',
        'The server returned an unexpected authentication response.',
      );
    }
  }

  @override
  Future<AuthUser?> restore(RequestCancellation cancellation) async {
    await sessions.ready();
    // Do not send a refresh mutation when there is no saved session at all.
    final cookies = await sessions.jar.loadForRequest(
      Uri.parse(graphql.endpoint),
    );
    if (cookies.isEmpty) return null;
    final data = await _operation(
      'query Me { me { $userFields wishlistCount unreadNotificationCount unreadMessageCount } }',
      {},
      cancellation,
    );
    if (data['me'] != null) {
      return AuthMapper.user(data['me'] as Map<String, dynamic>);
    }
    return refresh();
  }

  @override
  Future<AuthUser?> refresh() {
    final pending = _refreshing;
    if (pending != null) return pending;
    final epoch = _epoch;
    final future = () async {
      try {
        final result = await _mutate(
          'refreshToken',
          null,
          RequestCancellation(),
        );
        if (epoch != _epoch) return null;
        return result.user;
      } on AuthFailure catch (error) {
        if (error.code == 'UNAUTHENTICATED' || error.code == 'FORBIDDEN') {
          await sessions.clear();
          return null;
        }
        rethrow;
      }
    }();
    _refreshing = future;
    return future.whenComplete(() {
      if (identical(_refreshing, future)) _refreshing = null;
    });
  }

  @override
  Future<AuthResult> login(
    String identifier,
    String password,
    RequestCancellation cancellation,
  ) => _mutate('login', {
    'identifier': identifier.trim(),
    'password': password,
  }, cancellation);
  @override
  Future<AuthResult> register(
    RegistrationInput input,
    RequestCancellation cancellation,
  ) => _mutate(
    input.vendor ? 'registerVendor' : 'registerCustomer',
    AuthMapper.registration(input),
    cancellation,
  );
  @override
  Future<AuthResult> verifyEmail(
    String email,
    String code,
    RequestCancellation cancellation,
  ) => _mutate('verifyEmailOtp', {
    'email': email.trim(),
    'code': code,
  }, cancellation);
  @override
  Future<AuthResult> resendEmail(
    String email,
    RequestCancellation cancellation,
  ) => _mutate('resendEmailOtp', {'email': email.trim()}, cancellation);
  @override
  Future<AuthResult> forgotPassword(
    String identifier,
    RequestCancellation cancellation,
  ) => _mutate('forgotPassword', {
    'identifier': identifier.trim(),
  }, cancellation);
  @override
  Future<AuthResult> verifyReset(
    String identifier,
    String code,
    RequestCancellation cancellation,
  ) => _mutate('verifyResetOtp', {
    'identifier': identifier.trim(),
    'code': code,
  }, cancellation);
  @override
  Future<AuthResult> resetPassword(
    String token,
    String password,
    String confirmation,
    RequestCancellation cancellation,
  ) async {
    final result = await _mutate('resetPassword', {
      'resetToken': token,
      'password': password,
      'confirmPassword': confirmation,
    }, cancellation);
    _epoch++;
    await sessions.clear();
    return result;
  }

  @override
  Future<AuthResult> updateProfile({
    required String expectedUserId,
    required String firstName,
    required String lastName,
    String? profilePhotoToken,
    required RequestCancellation cancellation,
  }) => _mutate('updateProfile', {
    'expectedUserId': expectedUserId,
    'firstName': firstName.trim(),
    'lastName': lastName.trim(),
    'profilePhotoToken': ?profilePhotoToken,
  }, cancellation);

  @override
  Future<void> logout() async {
    _epoch++;
    // Wait for rotation before revoking: a late refresh must not re-create a
    // local session after logout or leave the newest refresh cookie unrevoked.
    try {
      await _refreshing;
    } catch (_) {
      /* Revoke with the current cookies. */
    }
    try {
      await _mutate('logout', null, RequestCancellation());
    } finally {
      await sessions.clear();
    }
  }

  @override
  Future<List<LegalVersion>> legalVersions(
    RequestCancellation cancellation,
  ) async {
    final data = await api.get(
      '/api/legal/current',
      cancelToken: _token(cancellation),
    );
    return List.unmodifiable(
      (data as List).map((e) {
        final j = e as Map<String, dynamic>;
        return LegalVersion(
          id: j['id'] as String,
          type: j['type'] as String,
          version: j['version'] as int,
          required: j['required'] == true || j['required'] == 1,
        );
      }),
    );
  }

  @override
  Future<LegalDocument> legalDocument(
    String type,
    RequestCancellation cancellation,
  ) async {
    if (!{'terms', 'privacy'}.contains(type)) {
      throw const AuthFailure('INVALID_DOCUMENT', 'Unknown document.');
    }
    final data = await api.get(
      '/api/cms/$type',
      cancelToken: _token(cancellation),
    ) as Map<String, dynamic>;
    final c = data['content'] as Map<String, dynamic>;
    return LegalDocument(
      id: data['id'] as String,
      title: c['title'] as String,
      version: data['version'] as int,
      introduction: c['introduction'] as String,
      sections: List.unmodifiable(
        (c['sections'] as List).map((e) {
          final s = e as Map<String, dynamic>;
          return LegalSection(
            id: s['id'] as String,
            title: s['title'] as String,
            body: s['body'] as String,
          );
        }),
      ),
    );
  }

  @override
  Future<ProfilePhotoUpload> uploadPhoto(
    String email,
    Uint8List bytes,
    RequestCancellation cancellation,
  ) async {
    final data = await _operation(
      'mutation UploadProfilePhoto(\$input: UploadPhotoInput!) { uploadProfilePhoto(input: \$input) { uploadToken url } }',
      {
        'input': {'email': email.trim(), 'base64': base64Encode(bytes)},
      },
      cancellation,
    );
    final photo = data['uploadProfilePhoto'] as Map<String, dynamic>;
    return ProfilePhotoUpload(
      token: photo['uploadToken'] as String,
      url: photo['url'] as String,
    );
  }
}
