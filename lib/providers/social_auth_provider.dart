import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show firebaseReady;
import 'auth_provider.dart';

const _notConfigured =
    'Social login isn\'t set up yet. Run `flutterfire configure` and enable '
    'Google/Facebook in Firebase + Supabase. Use email/password for now.';

/// Social login via **Firebase** (Google + Facebook), as requested.
///
/// IMPORTANT BRIDGE NOTE:
/// All app data + Row Level Security live in Supabase and key off
/// `auth.uid()`. A Firebase-only session can't read/write any rows, so after
/// Firebase authenticates the social user we exchange the provider token into
/// a Supabase session via `signInWithIdToken`. Firebase still drives the
/// social flow; Supabase is what the data layer authenticates against.
///
/// Setup required:
///  - Run `flutterfire configure` (generates real firebase_options.dart).
///  - Enable Google & Facebook providers in BOTH Firebase console and the
///    Supabase dashboard (Authentication -> Providers).
///  - Android: add SHA-1/SHA-256 to Firebase; iOS: add reversed client id
///    URL scheme. Facebook: configure app id in Info.plist / strings.xml.
class SocialAuthService {
  SocialAuthService(this._supabase);
  final SupabaseClient _supabase;

  final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  Future<void> signInWithGoogle() async {
    if (!firebaseReady) throw _notConfigured;
    // 1) Google account picker.
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) throw 'Google sign-in cancelled.';
    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    final accessToken = googleAuth.accessToken;
    if (idToken == null) throw 'No Google ID token returned.';

    // 2) Firebase sign-in (drives the social flow).
    final credential = fb.GoogleAuthProvider.credential(
      idToken: idToken,
      accessToken: accessToken,
    );
    await fb.FirebaseAuth.instance.signInWithCredential(credential);

    // 3) Bridge into a Supabase session so RLS-protected data works.
    await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
  }

  Future<void> signInWithFacebook() async {
    if (!firebaseReady) throw _notConfigured;
    // 1) Facebook login.
    final result = await FacebookAuth.instance
        .login(loginTracking: LoginTracking.limited, nonce: 'mindease');
    if (result.status != LoginStatus.success) {
      throw 'Facebook sign-in failed: ${result.message ?? result.status}';
    }
    final token = result.accessToken;
    if (token == null) throw 'No Facebook token returned.';

    // 2) Firebase sign-in.
    //    Limited login returns an OIDC token usable by both Firebase & Supabase.
    final oidcToken = token.tokenString;
    final credential = fb.OAuthProvider('facebook.com').credential(
      idToken: oidcToken,
      rawNonce: 'mindease',
    );
    await fb.FirebaseAuth.instance.signInWithCredential(credential);

    // 3) Bridge into Supabase.
    await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.facebook,
      idToken: oidcToken,
    );
  }

  Future<void> signOut() async {
    if (!firebaseReady) return; // nothing to sign out of
    try {
      await _googleSignIn.signOut();
      await FacebookAuth.instance.logOut();
      await fb.FirebaseAuth.instance.signOut();
    } catch (_) {/* ignore — Supabase sign-out still proceeds */}
  }
}

final socialAuthProvider = Provider<SocialAuthService>(
  (ref) => SocialAuthService(ref.watch(supabaseProvider)),
);
