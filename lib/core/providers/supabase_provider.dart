import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Global handle to the initialized Supabase client (see `main.dart`,
/// where `Supabase.initialize` runs before the app is created).
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Emits every auth state change (sign in / sign out / token refresh) so
/// the router and feature providers can react to the current session.
final authStateChangesProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(supabaseClientProvider).auth.onAuthStateChange;
});

/// Convenience accessor for the currently signed-in Supabase user, `null`
/// when signed out.
final currentSupabaseUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateChangesProvider).valueOrNull;
  return authState?.session?.user ??
      ref.watch(supabaseClientProvider).auth.currentUser;
});
