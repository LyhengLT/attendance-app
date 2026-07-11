import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants.dart';
import '../models/profile.dart';

/// Raw Supabase client.
final supabaseProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);

/// Flips to true once the splash screen's minimum display time has elapsed.
/// The router keeps the user on the splash until this is true.
final splashCompleteProvider = StateProvider<bool>((ref) => false);

/// Streams auth state changes (login / logout / token refresh).
/// go_router listens to this to re-run redirects.
final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(supabaseProvider).auth.onAuthStateChange;
});

/// The current Supabase session (null when logged out).
final sessionProvider = Provider<Session?>((ref) {
  // Re-read whenever auth state changes.
  ref.watch(authStateProvider);
  return ref.watch(supabaseProvider).auth.currentSession;
});

/// The logged-in user's profile (role lives here). Null when logged out.
final profileProvider = FutureProvider<Profile?>((ref) async {
  final session = ref.watch(sessionProvider);
  if (session == null) return null;

  final client = ref.watch(supabaseProvider);
  final data = await client
      .from(AppConstants.tProfiles)
      .select()
      .eq('id', session.user.id)
      .maybeSingle();

  if (data == null) return null;
  return Profile.fromMap(data);
});

/// Auth actions (login / logout).
class AuthController {
  AuthController(this._client);
  final SupabaseClient _client;

  Future<void> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Register a new employee. full_name is stored in user metadata; the
  /// `handle_new_user` trigger copies it into the profiles row.
  Future<void> signUp(String email, String password, String fullName) async {
    await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim(), 'role': 'employee'},
    );
  }

  /// "Skip login" — signs in as an anonymous guest so the app is fully usable
  /// without credentials. Requires Anonymous sign-ins enabled in Supabase
  /// (Authentication -> Sign In / Providers -> Allow anonymous sign-ins).
  Future<void> continueAsGuest() async {
    await _client.auth.signInAnonymously(
      data: {'full_name': 'Guest User', 'role': 'employee'},
    );
  }

  Future<void> signOut() => _client.auth.signOut();
}

final authControllerProvider = Provider<AuthController>(
  (ref) => AuthController(ref.watch(supabaseProvider)),
);
