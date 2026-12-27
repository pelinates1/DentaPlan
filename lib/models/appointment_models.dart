import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

enum AppointmentStatus {
  requested('requested', 'Onay Bekliyor', Color(0xFFEF4444)),
  confirmed('confirmed', 'Onaylandı', Color(0xFF22C55E)),
  completed('completed', 'Tamamlandı', Color(0xFF38BDF8)),
  cancelled('cancelled', 'İptal Edildi', Color(0xFFDC2626)),
  noShow('no_show', 'Randevuya Gelmedi', Color(0xFF64748B));

  const AppointmentStatus(this.code, this.label, this.color);

  final String code;
  final String label;
  final Color color;

  static AppointmentStatus fromCode(String? code) {
    return AppointmentStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => AppointmentStatus.requested,
    );
  }
}

class Appointment extends Equatable {
  const Appointment({
    required this.id,
    required this.patientId,
    required this.dentistId,
    required this.clinicId,
    required this.scheduledAt,
    this.durationMinutes = 30,
    this.reason = '',
    this.status = AppointmentStatus.requested,
    this.cancellationReason = '',
    this.patientName = '',
    this.dentistName = '',
    this.clinicName = '',
    this.treatmentPlanId,
    this.treatmentPlanTitle,
  });

  final String id;
  final String patientId;
  final String dentistId;
  final String clinicId;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String reason;
  final AppointmentStatus status;
  final String cancellationReason;
  final String patientName;
  final String dentistName;
  final String clinicName;
  final String? treatmentPlanId;
  final String? treatmentPlanTitle;

  /// True when the appointment is not completed/cancelled and more than
  /// 1 hour has passed since its scheduled time (or marked `no_show`).
  bool get isMissedWindow {
    if (status == AppointmentStatus.completed ||
        status == AppointmentStatus.cancelled) {
      return false;
    }
    if (status == AppointmentStatus.noShow) return true;
    return DateTime.now()
        .isAfter(scheduledAt.toLocal().add(const Duration(hours: 1)));
  }

  factory Appointment.fromJson(Map<String, dynamic> json) {
    final patientMap = json['patient'] as Map<String, dynamic>?;
    final dentistMap = json['dentist'] as Map<String, dynamic>?;
    final clinicMap = json['clinics'] as Map<String, dynamic>?;
    final planMap = json['treatment_plans'] as Map<String, dynamic>?;

    return Appointment(
      id: json['id'] as String? ?? '',
      patientId: json['patient_id'] as String? ?? '',
      dentistId: json['dentist_id'] as String? ?? '',
      clinicId: json['clinic_id'] as String? ?? '',
      scheduledAt: DateTime.tryParse(json['scheduled_at'] as String? ?? '') ??
          DateTime.now(),
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 30,
      reason: json['reason'] as String? ?? '',
      status: AppointmentStatus.fromCode(json['status'] as String?),
      cancellationReason: json['cancellation_reason'] as String? ?? '',
      patientName: patientMap?['full_name'] as String? ?? '',
      dentistName: dentistMap?['full_name'] as String? ?? '',
      clinicName: clinicMap?['name'] as String? ?? '',
      treatmentPlanId: json['treatment_plan_id'] as String?,
      treatmentPlanTitle: planMap?['title'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, scheduledAt, status, reason];
}

class SessionNote extends Equatable {
  const SessionNote({
    required this.id,
    required this.appointmentId,
    required this.dentistId,
    required this.clinicalSummary,
    this.prescriptionNote = '',
    this.postCareInstructions = '',
    this.nextVisitRecommendation = '',
    this.dentistName = '',
    this.createdAt,
  });

  final String id;
  final String appointmentId;
  final String dentistId;
  final String clinicalSummary;
  final String prescriptionNote;
  final String postCareInstructions;
  final String nextVisitRecommendation;
  final String dentistName;
  final DateTime? createdAt;

  factory SessionNote.fromJson(Map<String, dynamic> json) {
    final dentistMap = json['dentist'] as Map<String, dynamic>?;
    return SessionNote(
      id: json['id'] as String? ?? '',
      appointmentId: json['appointment_id'] as String? ?? '',
      dentistId: json['dentist_id'] as String? ?? '',
      clinicalSummary: json['clinical_summary'] as String? ?? '',
      prescriptionNote: json['prescription_note'] as String? ?? '',
      postCareInstructions: json['post_care_instructions'] as String? ?? '',
      nextVisitRecommendation:
          json['next_visit_recommendation'] as String? ?? '',
      dentistName: dentistMap?['full_name'] as String? ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props =>
      [id, appointmentId, clinicalSummary, postCareInstructions];
}
