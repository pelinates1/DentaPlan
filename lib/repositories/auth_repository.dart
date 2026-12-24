import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/errors/app_exception.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';

class AuthRepository {
  const AuthRepository(this._service);

  final SupabaseService _service;

  Stream<AuthState> get onAuthStateChange => _service.auth.onAuthStateChange;

  User? get currentAuthUser => _service.currentAuthUser;

  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _service.auth
          .signInWithPassword(
            email: email.trim(),
            password: password,
          )
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () => throw const NetworkException(
              'Sunucuya bağlanılamadı (zaman aşımı). İnternet bağlantınızı kontrol edip tekrar deneyin.',
            ),
          );
      final profile = await fetchCurrentUserProfile();
      if (profile == null) {
        throw const AuthAppException('Kullanıcı profili yüklenemedi.');
      }
      if (!profile.isActive) {
        await _service.auth.signOut();
        throw const AuthAppException(
          'Hesabınız pasife alınmış veya engellenmiştir. Lütfen Klinik Müdürü ile iletişime geçin.',
        );
      }
      return profile;
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<UserProfile?> signUp({
    required String fullName,
    required String email,
    required String password,
    String phone = '',
  }) async {
    try {
      final response = await _service.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone': phone.trim(),
        },
      );
      final identities = response.user?.identities;
      if (identities != null && identities.isEmpty) {
        throw const AuthAppException(
          'Bu e-posta adresiyle kayıtlı bir hesap zaten var.',
        );
      }
      if (response.session == null) {
        return null; // Email confirmation required in Supabase settings
      }
      return await fetchCurrentUserProfile();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _service.auth.resetPasswordForEmail(email.trim());
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  /// Sends Supabase's built-in 6-digit reauthentication verification code
  /// to the signed-in user's real email (works with default templates, no SMTP needed).
  Future<void> sendPasswordChangeCode() async {
    try {
      await _service.auth.reauthenticate();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  /// Verifies the 6-digit reauthentication code (nonce) from the user's email
  /// and updates the account password in Supabase Auth.
  Future<void> updatePasswordWithCode({
    required String code,
    required String newPassword,
  }) async {
    try {
      await _service.auth.updateUser(
        UserAttributes(
          password: newPassword,
          nonce: code.trim(),
        ),
      );
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> signOut() async {
    try {
      await _service.auth.signOut();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<UserProfile?> fetchCurrentUserProfile() async {
    final uid = _service.currentAuthUser?.id;
    if (uid == null) return null;
    try {
      final data = await _service.client
          .from('users')
          .select(
            '*, roles(id, code, name, description, priority, role_permissions(permissions(code)))',
          )
          .eq('id', uid)
          .single()
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () => throw const NetworkException(
              'Profil bilgileri yüklenirken bağlantı zaman aşımına uğradı. Lütfen tekrar deneyin.',
            ),
          );
      return UserProfile.fromJson(data);
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> updateMyBasicProfile({
    required String fullName,
    required String phone,
  }) async {
    final uid = _service.currentAuthUser?.id;
    if (uid == null) throw const AuthAppException('Oturum açık değil.');
    try {
      await _service.client.from('users').update({
        'full_name': fullName.trim(),
        'phone': phone.trim(),
      }).eq('id', uid);
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> updateMyAvatar(String avatarUrl) async {
    final uid = _service.currentAuthUser?.id;
    if (uid == null) throw const AuthAppException('Oturum açık değil.');
    try {
      await _service.client.from('users').update({
        'avatar_url': avatarUrl,
      }).eq('id', uid);
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<PatientMedicalProfile?> fetchPatientMedicalProfile(String userId) async {
    try {
      final data = await _service.client
          .from('patient_profiles')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      if (data == null) return null;
      return PatientMedicalProfile.fromJson(data);
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> savePatientMedicalProfile(PatientMedicalProfile profile) async {
    try {
      await _service.client.from('patient_profiles').upsert({
        'user_id': profile.userId,
        ...profile.toUpdateJson(),
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }
}
