import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/exceptions.dart';
import '../../../core/errors/failures.dart';

class AuthRepository {
  AuthRepository(this._client, {String? googleWebClientId})
    : _googleSignIn = GoogleSignIn(
        serverClientId: googleWebClientId?.isNotEmpty == true
            ? googleWebClientId
            : null,
        scopes: const ['email'],
      );

  final SupabaseClient _client;
  final GoogleSignIn _googleSignIn;

  GoTrueClient get _auth => _client.auth;

  User? get currentUser => _auth.currentUser;

  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String locale,
  }) async {
    try {
      await _auth.signUp(
        email: email.trim(),
        password: password,
        data: {'display_name': displayName.trim(), 'locale': locale},
      );
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithPassword(email: email.trim(), password: password);
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw const AuthFailure('cancelled');
      }
      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null) {
        throw const AuthFailure('missing_google_id_token');
      }
      await _auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: googleAuth.accessToken,
      );
    } catch (e) {
      if (e is Failure) rethrow;
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.resetPasswordForEmail(email.trim());
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> resendVerificationEmail(String email) async {
    try {
      await _auth.resend(type: OtpType.signup, email: email.trim());
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // ignore: Google session may not be active.
    }
    try {
      await _auth.signOut();
    } catch (e) {
      throw mapExceptionToFailure(e);
    }
  }
}
