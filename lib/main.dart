import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/supabase_config.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Supabase handles everything: auth (email/password, Google via ID token,
  // Facebook via OAuth, anonymous guest), database, realtime, storage, RLS.
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  runApp(const ProviderScope(child: MindEaseApp()));
}

/// Global shortcut to the Supabase client.
final supabase = Supabase.instance.client;
