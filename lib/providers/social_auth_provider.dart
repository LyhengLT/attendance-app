import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_provider.dart';

// Google OAuth client IDs (Google Cloud Console / GoogleService-Info.plist).
const _iosClientId = '935733278291-9bgvf15j0pb4jldstr3mcm4urhghte34.apps.googleusercontent.com';
const _webClientId = '935733278291-ilnufa6j1q5j7t6ssuqpbv2eao4riqtd.apps.googleusercontent.com';

/// Deep link for the Facebook browser OAuth flow (must match Info.plist +
/// Supabase → Auth → URL Configuration → Redirect URLs).
const kOAuthRedirect = 'com.example.mindeaseattendance://login-callback/';

/// Social login:
///  - Google: native GoogleSignIn -> Supabase signInWithIdToken.
///    Requires "Skip nonce checks" ON in Supabase's Google provider (iOS quirk).
///  - Facebook: Supabase browser OAuth (needs Facebook provider in Supabase).
class SocialAuthService {
  SocialAuthService(this._supabase);
  final SupabaseClient _supabase;

  final _googleSignIn = GoogleSignIn(
    clientId: _iosClientId,
    serverClientId: _webClientId,
    scopes: const ['email', 'profile'],
  );

  Future<void> signInWithGoogle() async {
    // Force a fresh account pick / token.
    try {
      await _googleSignIn.disconnect();
    } catch (_) {}
    await _googleSignIn.signOut();

    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) throw 'Google sign-in cancelled.';
    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null) throw 'No Google ID token returned.';

    await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: googleAuth.accessToken,
    );
  }

  Future<void> signInWithFacebook() async {
    await _supabase.auth.signInWithOAuth(
      OAuthProvider.facebook,
      redirectTo: kOAuthRedirect,
      // `public_profile` is always available in dev mode. Requesting `email`
      // needs the permission added to the app; drop it to avoid the greyed-out
      // consent screen. (Enable "Allow users without an email" in Supabase.)
      scopes: 'public_profile',
      // Open the system browser (Safari) instead of the in-app tab. The in-app
      // SFSafariViewController throws "Error while launching" and doesn't hand
      // the deep-link session back reliably on iOS.
      authScreenLaunchMode: LaunchMode.externalApplication,
    );
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }
}

final socialAuthProvider = Provider<SocialAuthService>(
  (ref) => SocialAuthService(ref.watch(supabaseProvider)),
);
