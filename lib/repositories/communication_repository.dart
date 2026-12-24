import '../core/errors/app_exception.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';

class CommunicationRepository {
  const CommunicationRepository(this._service);

  final SupabaseService _service;

  // --- Realtime Notifications ---
  Stream<List<AppNotification>> watchNotifications(String userId) {
    return _service.client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(AppNotification.fromJson).toList());
  }

  Future<void> markNotificationRead(String id) async {
    try {
      await _service.client
          .from('notifications')
          .update({'is_read': true}).eq('id', id);
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> markAllNotificationsRead(String userId) async {
    try {
      await _service.client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  // --- Reviews ---
  Future<List<DentistReview>> fetchDentistReviews(String dentistId) async {
    try {
      final rows = await _service.client
          .from('reviews')
          .select('*, patient:users!patient_id(full_name)')
          .eq('dentist_id', dentistId)
          .order('created_at', ascending: false);
      return (rows as List)
          .map((e) => DentistReview.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<List<Appointment>> fetchReviewableAppointments({
    required String patientId,
    required String dentistId,
  }) async {
    try {
      final appts = await _service.client
          .from('appointments')
          .select('*, clinics(name)')
          .eq('patient_id', patientId)
          .eq('dentist_id', dentistId)
          .eq('status', 'completed')
          .order('scheduled_at', ascending: false);

      final existing = await _service.client
          .from('reviews')
          .select('appointment_id')
          .eq('patient_id', patientId)
          .eq('dentist_id', dentistId);

      final reviewedIds = (existing as List)
          .map((e) => (e as Map<String, dynamic>)['appointment_id'] as String)
          .toSet();

      return (appts as List)
          .map((e) => Appointment.fromJson(e as Map<String, dynamic>))
          .where((a) => !reviewedIds.contains(a.id))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<MyStarRatings> fetchMyRatings(String patientId) async {
    try {
      final rows = await _service.client
          .from('reviews')
          .select('dentist_id, rating, clinic_id, clinic_rating, created_at')
          .eq('patient_id', patientId)
          .order('created_at', ascending: false);

      final doctorMap = <String, int>{};
      final clinicMap = <String, int>{};

      for (final raw in rows as List) {
        final row = raw as Map<String, dynamic>;
        final dentistId = row['dentist_id'] as String?;
        final rating = (row['rating'] as num?)?.toInt();
        if (dentistId != null &&
            rating != null &&
            !doctorMap.containsKey(dentistId)) {
          doctorMap[dentistId] = rating;
        }
        final clinicId = row['clinic_id'] as String?;
        final clinicRating = (row['clinic_rating'] as num?)?.toInt();
        if (clinicId != null &&
            clinicRating != null &&
            !clinicMap.containsKey(clinicId)) {
          clinicMap[clinicId] = clinicRating;
        }
      }

      return MyStarRatings(
        doctorRatings: doctorMap,
        clinicRatings: clinicMap,
      );
    } catch (_) {
      // Graceful fallback if clinic_id/clinic_rating columns are not yet migrated
      try {
        final rows = await _service.client
            .from('reviews')
            .select('dentist_id, rating, created_at')
            .eq('patient_id', patientId)
            .order('created_at', ascending: false);
        final doctorMap = <String, int>{};
        for (final raw in rows as List) {
          final row = raw as Map<String, dynamic>;
          final dentistId = row['dentist_id'] as String?;
          final rating = (row['rating'] as num?)?.toInt();
          if (dentistId != null &&
              rating != null &&
              !doctorMap.containsKey(dentistId)) {
            doctorMap[dentistId] = rating;
          }
        }
        return MyStarRatings(doctorRatings: doctorMap);
      } catch (e) {
        throw ErrorMapper.from(e);
      }
    }
  }

  Future<void> upsertStarRating({
    required String targetType,
    required String targetId,
    required int stars,
  }) async {
    try {
      await _service.client.rpc(
        'upsert_star_rating',
        params: {
          'p_target_type': targetType,
          'p_target_id': targetId,
          'p_stars': stars,
        },
      );
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> submitReview({
    required String appointmentId,
    required String dentistId,
    required int rating,
    required String comment,
  }) async {
    final patientId = _service.currentAuthUser?.id;
    if (patientId == null) throw const AuthAppException('Oturum açık değil.');
    try {
      await _service.client.from('reviews').insert({
        'appointment_id': appointmentId,
        'patient_id': patientId,
        'dentist_id': dentistId,
        'rating': rating,
        'comment': comment.trim(),
      });
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }
}
