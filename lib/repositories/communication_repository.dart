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
