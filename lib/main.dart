import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/firebase_options.dart';
import 'core/supabase_config.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase — OPTIONAL. Only used for Google + Facebook social sign-in.
  // The app runs fine on Supabase email/password without it. We skip init
  // while firebase_options.dart still holds placeholder values, so the app
  // doesn't crash before you've run `flutterfire configure`.
  await _maybeInitFirebase();

  // Supabase — auth (email/password), database, realtime, RLS.
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
  );

  runApp(const ProviderScope(child: MindEaseApp()));
}

/// True once Firebase has been initialized successfully. Social-login buttons
/// check this so they can show a friendly message instead of crashing.
bool firebaseReady = false;

Future<void> _maybeInitFirebase() async {
  // Detect the committed placeholder so we don't try to init a fake project.
  if (DefaultFirebaseOptions.currentPlatform.apiKey == 'REPLACE_ME') {
    firebaseReady = false;
    return;
  }
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    firebaseReady = true;
  } catch (_) {
    firebaseReady = false; // never block app launch on Firebase
  }
}

/// Global shortcut to the Supabase client.
final supabase = Supabase.instance.client;
