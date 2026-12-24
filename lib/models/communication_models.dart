import 'package:equatable/equatable.dart';

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.relatedEntityId,
    this.isRead = false,
  });

  final String id;
  final String userId;
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? relatedEntityId;
  final bool isRead;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      type: json['type'] as String? ?? 'system',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      relatedEntityId: json['related_entity_id'] as String?,
      isRead: json['is_read'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [id, title, isRead, createdAt];
}

class DentistReview extends Equatable {
  const DentistReview({
    required this.id,
    required this.appointmentId,
    required this.patientId,
    required this.dentistId,
    required this.rating,
    required this.createdAt,
    this.comment = '',
    this.patientName = '',
  });

  final String id;
  final String appointmentId;
  final String patientId;
  final String dentistId;
  final int rating;
  final String comment;
  final String patientName;
  final DateTime createdAt;

  factory DentistReview.fromJson(Map<String, dynamic> json) {
    final patientMap = json['patient'] as Map<String, dynamic>?;
    return DentistReview(
      id: json['id'] as String? ?? '',
      appointmentId: json['appointment_id'] as String? ?? '',
      patientId: json['patient_id'] as String? ?? '',
      dentistId: json['dentist_id'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: json['comment'] as String? ?? '',
      patientName: patientMap?['full_name'] as String? ?? 'Hasta',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, rating, comment, createdAt];
}

class MyStarRatings extends Equatable {
  const MyStarRatings({
    this.doctorRatings = const {},
    this.clinicRatings = const {},
  });

  final Map<String, int> doctorRatings;
  final Map<String, int> clinicRatings;

  @override
  List<Object?> get props => [doctorRatings, clinicRatings];
}

class AuditLog extends Equatable {
  const AuditLog({
    required this.id,
    required this.action,
    required this.entityType,
    required this.createdAt,
    this.actorName = 'Sistem',
    this.entityId,
    this.metadata = const {},
  });

  final String id;
  final String action;
  final String entityType;
  final String actorName;
  final String? entityId;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  factory AuditLog.fromJson(Map<String, dynamic> json) {
    final actorMap = json['actor'] as Map<String, dynamic>?;
    return AuditLog(
      id: json['id'] as String? ?? '',
      action: json['action'] as String? ?? '',
      entityType: json['entity_type'] as String? ?? '',
      actorName: actorMap?['full_name'] as String? ?? 'Sistem',
      entityId: json['entity_id'] as String?,
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? const {},
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, action, entityType, createdAt];
}

class CategoryStat extends Equatable {
  const CategoryStat({
    required this.categoryName,
    required this.itemCount,
    this.colorHex = '#0EA5E9',
  });

  final String categoryName;
  final int itemCount;
  final String colorHex;

  factory CategoryStat.fromJson(Map<String, dynamic> json) {
    return CategoryStat(
      categoryName: json['category_name'] as String? ?? '',
      itemCount: (json['item_count'] as num?)?.toInt() ?? 0,
      colorHex: json['color_hex'] as String? ?? '#0EA5E9',
    );
  }

  @override
  List<Object?> get props => [categoryName, itemCount];
}

class ClinicAnalyticsSummary extends Equatable {
  const ClinicAnalyticsSummary({
    this.totalPatients = 0,
    this.totalDentists = 0,
    this.totalAppointments = 0,
    this.completedAppointments = 0,
    this.activeTreatmentPlans = 0,
    this.completedTreatmentPlans = 0,
    this.totalRevenue = 0,
    this.pendingReceivables = 0,
    this.categoryBreakdown = const [],
  });

  final int totalPatients;
  final int totalDentists;
  final int totalAppointments;
  final int completedAppointments;
  final int activeTreatmentPlans;
  final int completedTreatmentPlans;
  final double totalRevenue;
  final double pendingReceivables;
  final List<CategoryStat> categoryBreakdown;

  factory ClinicAnalyticsSummary.fromJson(Map<String, dynamic> json) {
    final rawBreakdown = json['category_breakdown'] as List<dynamic>? ?? const [];
    return ClinicAnalyticsSummary(
      totalPatients: (json['total_patients'] as num?)?.toInt() ?? 0,
      totalDentists: (json['total_dentists'] as num?)?.toInt() ?? 0,
      totalAppointments: (json['total_appointments'] as num?)?.toInt() ?? 0,
      completedAppointments:
          (json['completed_appointments'] as num?)?.toInt() ?? 0,
      activeTreatmentPlans:
          (json['active_treatment_plans'] as num?)?.toInt() ?? 0,
      completedTreatmentPlans:
          (json['completed_treatment_plans'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0,
      pendingReceivables:
          (json['pending_receivables'] as num?)?.toDouble() ?? 0,
      categoryBreakdown: rawBreakdown
          .map((e) => CategoryStat.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  List<Object?> get props => [
        totalPatients,
        totalAppointments,
        totalRevenue,
        pendingReceivables,
        categoryBreakdown,
      ];
}
