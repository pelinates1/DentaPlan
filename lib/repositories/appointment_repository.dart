import '../core/errors/app_exception.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';

class AppointmentRepository {
  const AppointmentRepository(this._service);

  final SupabaseService _service;

  Future<List<Appointment>> fetchAppointments() async {
    try {
      final rows = await _service.client
          .from('appointments')
          .select(
            '*, patient:users!patient_id(full_name), dentist:users!dentist_id(full_name), clinics(name), treatment_plans(title)',
          )
          .order('scheduled_at', ascending: false);
      return (rows as List)
          .map((e) => Appointment.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<Appointment> fetchAppointmentDetail(String id) async {
    try {
      final data = await _service.client
          .from('appointments')
          .select(
            '*, patient:users!patient_id(full_name), dentist:users!dentist_id(full_name), clinics(name), treatment_plans(title)',
          )
          .eq('id', id)
          .single();
      return Appointment.fromJson(data);
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<String> createAppointment({
    required String patientId,
    required String dentistId,
    required String clinicId,
    required DateTime scheduledAt,
    int durationMinutes = 30,
    String reason = '',
    String? treatmentPlanId,
  }) async {
    try {
      final row = await _service.client
          .from('appointments')
          .insert({
            'patient_id': patientId,
            'dentist_id': dentistId,
            'clinic_id': clinicId,
            'scheduled_at': scheduledAt.toUtc().toIso8601String(),
            'duration_minutes': durationMinutes,
            'reason': reason.trim(),
            'treatment_plan_id': treatmentPlanId,
            'status': 'requested',
          })
          .select('id')
          .single();

      final id = row['id'] as String;
      await _service.client.from('notifications').insert({
        'user_id': dentistId,
        'type': 'appointment',
        'title': 'Yeni Randevu Talebi',
        'body': 'Yeni bir hasta randevu talebi onayınızı bekliyor.',
        'related_entity_id': id,
      });
      return id;
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> updateAppointmentStatus({
    required String appointmentId,
    required AppointmentStatus status,
    required String notifyUserId,
    String cancellationReason = '',
  }) async {
    try {
      await _service.client.from('appointments').update({
        'status': status.code,
        'cancellation_reason': cancellationReason.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', appointmentId);

      await _service.client.from('notifications').insert({
        'user_id': notifyUserId,
        'type': 'appointment',
        'title': 'Randevu Durumu: ${status.label}',
        'body': 'Randevunuz "${status.label}" olarak güncellendi.',
        'related_entity_id': appointmentId,
      });
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<List<SessionNote>> fetchSessionNotes(String appointmentId) async {
    try {
      final rows = await _service.client
          .from('session_notes')
          .select('*, dentist:users!dentist_id(full_name)')
          .eq('appointment_id', appointmentId)
          .order('created_at', ascending: false);
      return (rows as List)
          .map((e) => SessionNote.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> addSessionNote({
    required String appointmentId,
    required String patientId,
    required String clinicalSummary,
    String prescriptionNote = '',
    String postCareInstructions = '',
    String nextVisitRecommendation = '',
  }) async {
    final dentistId = _service.currentAuthUser?.id;
    if (dentistId == null) throw const AuthAppException('Oturum açık değil.');
    try {
      await _service.client.from('session_notes').insert({
        'appointment_id': appointmentId,
        'dentist_id': dentistId,
        'clinical_summary': clinicalSummary.trim(),
        'prescription_note': prescriptionNote.trim(),
        'post_care_instructions': postCareInstructions.trim(),
        'next_visit_recommendation': nextVisitRecommendation.trim(),
      });

      await _service.client.from('notifications').insert({
        'user_id': patientId,
        'type': 'session_note',
        'title': 'Seans Notu ve Bakım Talimatı Eklendi',
        'body': 'Hekiminiz son seansınız için işlem sonrası bakım talimatlarını paylaştı.',
        'related_entity_id': appointmentId,
      });
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }
}
