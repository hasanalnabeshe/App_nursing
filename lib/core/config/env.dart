import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Typed access to environment variables loaded from `.env`.
///
/// The `.env` file is not committed to the repository (see `.env.example`
/// for the required keys). It must be loaded once via [Env.load] before
/// [Env.supabaseUrl] / [Env.supabaseAnonKey] are read, which happens in
/// `main.dart` prior to `runApp`.
class Env {
  Env._();

  static Future<void> load() => dotenv.load(fileName: '.env');

  static String get supabaseUrl => dotenv.get('SUPABASE_URL');

  static String get supabaseAnonKey => dotenv.get('SUPABASE_ANON_KEY');

  static String get googleWebClientId =>
      dotenv.maybeGet('GOOGLE_WEB_CLIENT_ID') ?? '';
}
