import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/utils/request_cancellation.dart';
import '../../auth.dart';
import '../../../notifications/notifications_ui.dart';
import '../../../notifications/notifications.dart' show pushConfigured;

class SessionController extends AsyncNotifier<AuthUser?> {
  Timer? _timer;
  int _generation = 0;
  @override
  Future<AuthUser?> build() async {
    final generation = ++_generation;
    final repository = ref.watch(authRepositoryProvider);
    final cancellation = RequestCancellation();
    ref.onDispose(() {
      _timer?.cancel();
      cancellation.cancel();
      _generation++;
    });
    final user = await repository.restore(cancellation);
    if (generation != _generation) return state.asData?.value;
    if (ref.mounted) _schedule(user);
    return user;
  }

  void _schedule(AuthUser? user) {
    _timer?.cancel();
    if (user != null) {
      _timer = Timer.periodic(const Duration(minutes: 8), (_) {
        unawaited(refreshSession());
      });
    }
  }

  void adopt(AuthUser? user) {
    _generation++;
    state = AsyncData(user);
    _schedule(user);
  }

  int get generation => _generation;

  bool adoptProfile(AuthUser user, int expectedGeneration) {
    if (_generation != expectedGeneration ||
        state.asData?.value?.id != user.id) {
      return false;
    }
    adopt(user);
    return true;
  }

  Future<bool> refreshSession() async {
    if (state.asData?.value == null) return false;
    final generation = _generation;
    try {
      final user = await ref.read(authRepositoryProvider).refresh();
      if (!ref.mounted || generation != _generation) return false;
      state = AsyncData(user);
      _schedule(user);
      return user != null;
    } catch (_) {
      return false; /* Keep the snapshot offline; private APIs still authorize on the server. */
    }
  }

  Future<void> signOut() async {
    _generation++;
    _timer?.cancel();
    try {
      if (pushConfigured) {
        try {
          await ref.read(pushServiceProvider).disable();
        } catch (_) {
          /* Server session revocation remains authoritative. */
        }
      }
      await ref.read(authRepositoryProvider).logout();
    } finally {
      if (ref.mounted) state = const AsyncData(null);
    }
  }
}

final authSessionProvider = AsyncNotifierProvider<SessionController, AuthUser?>(
  SessionController.new,
);

/// Shared messaging identity. Customer-only payments/workspace keep their own
/// narrower provider. Role and vendor eligibility changes dispose communication.
final communicationIdentityProvider = Provider<String?>(
  (ref) => ref.watch(
    authSessionProvider.select((s) {
      final u = s.asData?.value;
      if (u?.role == 'Customer') return u!.id;
      if (u?.role == 'Vendor' &&
          u!.vendor?.verificationStatus == 'Approved' &&
          u.vendor!.active) {
        return 'Vendor:${u.id}:${u.vendor!.id}';
      }
      return null;
    }),
  ),
);
String communicationPath(String path, String role) =>
    role == 'Vendor' &&
        (path == '/chat' ||
            path.startsWith('/chat/') ||
            path == '/notifications' ||
            path.startsWith('/notifications/'))
    ? '/vendor$path'
    : path;

class AuthFlowState {
  const AuthFlowState({
    this.identifier = '',
    this.vendor = false,
    this.resetToken = '',
  });
  final String identifier, resetToken;
  final bool vendor;
}

class AuthFlowController extends Notifier<AuthFlowState> {
  @override
  AuthFlowState build() => const AuthFlowState();
  void identify(String identifier, {bool vendor = false}) =>
      state = AuthFlowState(identifier: identifier, vendor: vendor);
  void authorizeReset(String token) =>
      state = AuthFlowState(identifier: state.identifier, resetToken: token);
  void clear() => state = const AuthFlowState();
}

final authFlowProvider = NotifierProvider<AuthFlowController, AuthFlowState>(
  AuthFlowController.new,
);
