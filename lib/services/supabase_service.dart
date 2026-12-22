import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/supabase_config.dart';
import '../core/errors/app_exception.dart';

/// Central gateway to the Supabase remote client so UI never calls Supabase directly.
class SupabaseService {
  const SupabaseService();

  SupabaseClient get client {
    if (!SupabaseConfig.isConfigured) {
      throw AuthAppException(
        SupabaseConfig.configError ?? 'Supabase bağlantısı yapılandırılmadı.',
      );
    }
    return Supabase.instance.client;
  }

  GoTrueClient get auth => client.auth;

  User? get currentAuthUser =>
      SupabaseConfig.isConfigured ? Supabase.instance.client.auth.currentUser : null;
}
