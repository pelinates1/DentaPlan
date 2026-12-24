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

  Future<Set<String>> fetchDoctorBusySlots({
    required String dentistId,
    required DateTime day,
  }) async {
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    try {
      final rows = await _service.client.rpc(
        'get_doctor_booked_slots',
        params: {
          'p_dentist_id': dentistId,
          'p_day_start': dayStart.toUtc().toIso8601String(),
          'p_day_end': dayEnd.toUtc().toIso8601String(),
        },
      );
      final slots = <String>{};
      if (rows is List) {
        for (final row in rows) {
          final raw = (row as Map<String, dynamic>)['scheduled_at'] as String?;
          final dt = raw != null ? DateTime.tryParse(raw)?.toLocal() : null;
          if (dt != null) {
            final hh = dt.hour.toString().padLeft(2, '0');
            final mm = dt.minute.toString().padLeft(2, '0');
            slots.add('$hh:$mm');
          }
        }
      }
      return slots;
    } catch (_) {
      // Fallback safely if RPC is not yet installed on remote Supabase
      return <String>{};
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
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> completeAppointmentWithCareNote({
    required String appointmentId,
    required String patientId,
    required String postCareInstructions,
    String clinicalSummary = '',
  }) async {
    try {
      await _service.client.from('appointments').update({
        'status': AppointmentStatus.completed.code,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', appointmentId);

      if (postCareInstructions.trim().isNotEmpty ||
          clinicalSummary.trim().isNotEmpty) {
        await addSessionNote(
          appointmentId: appointmentId,
          patientId: patientId,
          clinicalSummary: clinicalSummary.trim().isNotEmpty
              ? clinicalSummary.trim()
              : 'Seans tamamlandı.',
          postCareInstructions: postCareInstructions.trim(),
        );
      }
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }
}
