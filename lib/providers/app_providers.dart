import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/supabase_config.dart';
import '../models/models.dart';
import '../repositories/admin_repository.dart';
import '../repositories/appointment_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/clinic_repository.dart';
import '../repositories/communication_repository.dart';
import '../repositories/payment_repository.dart';
import '../repositories/treatment_repository.dart';
import '../services/supabase_service.dart';

// --- Core Service & Repositories ---
final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return const SupabaseService();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseServiceProvider));
});

final clinicRepositoryProvider = Provider<ClinicRepository>((ref) {
  return ClinicRepository(ref.watch(supabaseServiceProvider));
});

final treatmentRepositoryProvider = Provider<TreatmentRepository>((ref) {
  return TreatmentRepository(ref.watch(supabaseServiceProvider));
});

final appointmentRepositoryProvider = Provider<AppointmentRepository>((ref) {
  return AppointmentRepository(ref.watch(supabaseServiceProvider));
});

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository(ref.watch(supabaseServiceProvider));
});

final communicationRepositoryProvider = Provider<CommunicationRepository>((ref) {
  return CommunicationRepository(ref.watch(supabaseServiceProvider));
});

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(supabaseServiceProvider));
});

// --- Theme (Default: Gece & Buz Mavi Dark Theme) ---
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

// --- Auth & Current User ---
class CurrentUserNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    if (!SupabaseConfig.isConfigured) return null;
    final repo = ref.read(authRepositoryProvider);
    final sub = repo.onAuthStateChange.listen((authState) {
      if (authState.event == AuthChangeEvent.initialSession) return;
      if (authState.event == AuthChangeEvent.signedOut) {
        state = const AsyncData(null);
        return;
      }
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
    if (!state.hasValue) {
      state = const AsyncLoading();
    }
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

// --- Clinics, Dentists, Catalog ---
final clinicsProvider = FutureProvider<List<Clinic>>((ref) {
  return ref.watch(clinicRepositoryProvider).fetchClinics();
});

final dentistsProvider = FutureProvider<List<DentistProfile>>((ref) {
  return ref.watch(clinicRepositoryProvider).fetchDentists();
});

final dentistDetailProvider =
    FutureProvider.family<DentistProfile, String>((ref, dentistId) {
  return ref.watch(clinicRepositoryProvider).fetchDentistById(dentistId);
});

final categoriesProvider = FutureProvider<List<TreatmentCategory>>((ref) {
  return ref.watch(clinicRepositoryProvider).fetchCategories();
});

final proceduresProvider = FutureProvider<List<DentalProcedure>>((ref) {
  return ref.watch(clinicRepositoryProvider).fetchProcedures();
});

final popularityCountsProvider =
    FutureProvider<Map<String, Map<String, int>>>((ref) {
  return ref.watch(clinicRepositoryProvider).fetchPopularityCounts();
});

final patientsProvider = FutureProvider<List<UserProfile>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u.valueOrNull?.id));
  if (uid == null) return Future.value(const []);
  return ref.watch(clinicRepositoryProvider).fetchPatients();
});

// --- Medical Profile & Odontogram ---
final patientMedicalProfileProvider =
    FutureProvider.family<PatientMedicalProfile?, String>((ref, userId) {
  return ref.watch(authRepositoryProvider).fetchPatientMedicalProfile(userId);
});

final toothChartProvider =
    FutureProvider.family<Map<int, ToothRecord>, String>((ref, patientId) {
  return ref.watch(treatmentRepositoryProvider).fetchToothChart(patientId);
});

// --- Treatments ---
final treatmentPlansProvider = FutureProvider<List<TreatmentPlan>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u.valueOrNull?.id));
  if (uid == null) return Future.value(const []);
  return ref.watch(treatmentRepositoryProvider).fetchTreatmentPlans();
});

final treatmentPlanDetailProvider =
    FutureProvider.family<TreatmentPlan, String>((ref, planId) {
  return ref.watch(treatmentRepositoryProvider).fetchTreatmentPlanDetail(planId);
});

// --- Appointments & Session Notes ---
final appointmentsProvider = FutureProvider<List<Appointment>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u.valueOrNull?.id));
  if (uid == null) return Future.value(const []);
  return ref.watch(appointmentRepositoryProvider).fetchAppointments();
});

final appointmentDetailProvider =
    FutureProvider.family<Appointment, String>((ref, id) {
  return ref.watch(appointmentRepositoryProvider).fetchAppointmentDetail(id);
});

final sessionNotesProvider =
    FutureProvider.family<List<SessionNote>, String>((ref, appointmentId) {
  return ref.watch(appointmentRepositoryProvider).fetchSessionNotes(appointmentId);
});

// --- Payments ---
final paymentPlansProvider = FutureProvider<List<PaymentPlan>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u.valueOrNull?.id));
  if (uid == null) return Future.value(const []);
  return ref.watch(paymentRepositoryProvider).fetchPaymentPlans();
});

// --- Realtime Notifications ---
final notificationsStreamProvider =
    StreamProvider<List<AppNotification>>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null || !SupabaseConfig.isConfigured) {
    return const Stream.empty();
  }
  return ref.watch(communicationRepositoryProvider).watchNotifications(user.id);
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsStreamProvider).valueOrNull ?? const [];
  return items.where((n) => !n.isRead).length;
});

// --- Admin Analytics, Staff & Weekly Audit Logs ---
final clinicAnalyticsProvider = FutureProvider<ClinicAnalyticsSummary>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u.valueOrNull?.id));
  if (uid == null) return Future.value(const ClinicAnalyticsSummary());
  return ref.watch(adminRepositoryProvider).fetchClinicAnalytics();
});

final weeklyAuditLogsProvider = FutureProvider<List<AuditLog>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u.valueOrNull?.id));
  if (uid == null) return Future.value(const []);
  return ref.watch(adminRepositoryProvider).fetchWeeklyAuditLogs();
});

final staffMembersProvider = FutureProvider<List<StaffMember>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u.valueOrNull?.id));
  if (uid == null) return Future.value(const []);
  return ref.watch(adminRepositoryProvider).fetchStaffMembers();
});

// --- Patient's Own Star Ratings ---
final myRatingsProvider = FutureProvider<MyStarRatings>((ref) async {
  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null || !SupabaseConfig.isConfigured) {
    return const MyStarRatings();
  }
  return ref.watch(communicationRepositoryProvider).fetchMyRatings(user.id);
});
