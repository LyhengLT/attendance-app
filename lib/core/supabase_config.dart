/// Supabase connection config.
///
/// Replace these with your project's values from:
/// Supabase Dashboard -> Project Settings -> API
///
/// Tip: for production, pass via --dart-define instead of hardcoding:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://argjovtygkpiezpyhpya.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFyZ2pvdnR5Z2twaWV6cHlocHlhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODI2OTI4NjUsImV4cCI6MjA5ODI2ODg2NX0.ql1iSgIIDaij4gEisBTbzh-C4S0Os4smnB5Kjni5YcU',
  );
}
