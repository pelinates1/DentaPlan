import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  SupabaseConfig._();

  static const String _defineUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _defineAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool _isConfigured = false;
  static String? _configError;
  static String _resolvedUrl = '';
  static String _resolvedAnonKey = '';

  static bool get isConfigured => _isConfigured;
  static String? get configError => _configError;
  static String get currentUrl => _resolvedUrl;
  static String get currentAnonKey => _resolvedAnonKey;

  static Future<void> initialize() async {
    if (_defineUrl.isEmpty || _defineAnonKey.isEmpty) {
      for (final candidate in const [
        'assets/env/supabase.env',
        'assets/env/.env',
        '.env',
      ]) {
        try {
          await dotenv.load(fileName: candidate);
          break;
        } catch (_) {
          // Try next candidate
        }
      }
    }

    final url = _defineUrl.isNotEmpty
        ? _defineUrl
        : (dotenv.isInitialized ? (dotenv.env['SUPABASE_URL'] ?? '') : '');
    final anonKey = _defineAnonKey.isNotEmpty
        ? _defineAnonKey
        : (dotenv.isInitialized ? (dotenv.env['SUPABASE_ANON_KEY'] ?? '') : '');

    if (url.isEmpty ||
        anonKey.isEmpty ||
        url.contains('YOUR-PROJECT-REF') ||
        anonKey.contains('YOUR-SUPABASE-ANON')) {
      _isConfigured = false;
      _configError =
          'Supabase bağlantı bilgileri (.env) tanımlanmamış. Lütfen supabase/README.md adımlarını izleyerek SUPABASE_URL ve SUPABASE_ANON_KEY değerlerini girin.';
      return;
    }

    await Supabase.initialize(
      url: url,
      publishableKey: anonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
    _resolvedUrl = url;
    _resolvedAnonKey = anonKey;
    _isConfigured = true;
    _configError = null;
  }
}
