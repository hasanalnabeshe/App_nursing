import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/errors/failures.dart';
import '../../../core/models/profile.dart';
import '../../../core/providers/supabase_provider.dart';
import '../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(supabaseClientProvider),
    googleWebClientId: Env.googleWebClientId,
  );
});

/// The signed-in user's profile row, kept in sync with auth state changes
/// and refreshable after edits via [ref.invalidate].
final currentProfileProvider = FutureProvider<Profile?>((ref) async {
  final user = ref.watch(currentSupabaseUserProvider);
  if (user == null) return null;
  final client = ref.watch(supabaseClientProvider);
  final data = await client
      .from('profiles')
      .select()
      .eq('id', user.id)
      .maybeSingle();
  return data == null ? null : Profile.fromJson(data);
});

enum AuthActionStatus { idle, loading, success, error }

class AuthActionState {
  const AuthActionState({
    this.status = AuthActionStatus.idle,
    this.errorMessage,
  });

  final AuthActionStatus status;
  final String? errorMessage;

  bool get isLoading => status == AuthActionStatus.loading;
}

/// Drives sign-in / sign-up / password-reset actions from the auth
/// screens, exposing a simple loading/error state the UI can render.
class AuthController extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<bool> _run(Future<void> Function() action) async {
    state = const AuthActionState(status: AuthActionStatus.loading);
    try {
      await action();
      state = const AuthActionState(status: AuthActionStatus.success);
      return true;
    } catch (e) {
      final message = e is Failure ? e.message : e.toString();
      state = AuthActionState(
        status: AuthActionStatus.error,
        errorMessage: message,
      );
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
    required String locale,
  }) => _run(
    () => _repository.signUpWithEmail(
      email: email,
      password: password,
      displayName: displayName,
      locale: locale,
    ),
  );

  Future<bool> signIn({required String email, required String password}) =>
      _run(() => _repository.signInWithEmail(email: email, password: password));

  Future<bool> signInWithGoogle() => _run(_repository.signInWithGoogle);

  Future<bool> sendPasswordReset(String email) =>
      _run(() => _repository.sendPasswordResetEmail(email));

  Future<bool> resendVerificationEmail(String email) =>
      _run(() => _repository.resendVerificationEmail(email));

  Future<void> signOut() => _repository.signOut();

  void reset() => state = const AuthActionState();
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthActionState>(AuthController.new);
