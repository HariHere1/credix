import 'package:supabase_flutter/supabase_flutter.dart';

/// Initializes the shared Supabase client from Flutter compile-time values.
///
/// Pass `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` with `--dart-define`.
/// The publishable key is public client configuration; never pass a secret key.
abstract final class SupabaseConfig {
  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isConfigured => _url.isNotEmpty && _publishableKey.isNotEmpty;

  static Future<void> initialize() async {
    if (_url.isEmpty || _publishableKey.isEmpty) {
      throw StateError(
        'Supabase is not configured. Run the app with '
        '--dart-define=SUPABASE_URL=... and '
        '--dart-define=SUPABASE_PUBLISHABLE_KEY=...',
      );
    }

    await Supabase.initialize(
      url: _url,
      publishableKey: _publishableKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
