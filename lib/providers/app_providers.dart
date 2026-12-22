import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/config/supabase_config.dart';
import '../models/models.dart';
import '../repositories/auth_repository.dart';
import '../services/supabase_service.dart';

// --- Core Service & Auth Repository ---
final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return const SupabaseService();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseServiceProvider));
});

// --- Theme (Default: Gece & Buz Mavi Dark Theme) ---
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

// --- Auth & Current User ---
class CurrentUserNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    if (!SupabaseConfig.isConfigured) return null;
    final repo = ref.read(authRepositoryProvider);
    final sub = repo.onAuthStateChange.listen((_) {
      refresh();
    });
    ref.onDispose(sub.cancel);
    return repo.fetchCurrentUserProfile();
  }

  Future<void> refresh() async {
    if (!SupabaseConfig.isConfigured) {
      state = const AsyncData(null);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).fetchCurrentUserProfile(),
    );
  }

  Future<void> signIn(String email, String password) async {
    final profile = await ref.read(authRepositoryProvider).signIn(
          email: email,
          password: password,
        );
    state = AsyncData(profile);
  }

  Future<UserProfile?> signUp({
    required String fullName,
    required String email,
    required String password,
    String phone = '',
  }) async {
    final profile = await ref.read(authRepositoryProvider).signUp(
          fullName: fullName,
          email: email,
          password: password,
          phone: phone,
        );
    if (profile != null) {
      state = AsyncData(profile);
    }
    return profile;
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(null);
  }
}

final currentUserProvider =
    AsyncNotifierProvider<CurrentUserNotifier, UserProfile?>(
  CurrentUserNotifier.new,
);
