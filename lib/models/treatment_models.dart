import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

enum ToothStatus {
  healthy('healthy', 'Sağlıklı', Color(0xFFE2E8F0)),
  planned('planned', 'Planlandı', Color(0xFF7C3AED)),
  caries('caries', 'Çürük', Color(0xFFDC2626)),
  filling('filling', 'Dolgulu', Color(0xFF0284C7)),
  rootCanal('root_canal', 'Kanal Tedavisi', Color(0xFFEA580C)),
  crown('crown', 'Kaplama / Kuron', Color(0xFFD97706)),
  implant('implant', 'İmplant', Color(0xFF059669)),
  missing('missing', 'Eksik', Color(0xFF64748B));

  const ToothStatus(this.code, this.label, this.color);

  final String code;
  final String label;
  final Color color;

  static ToothStatus fromCode(String? code) {
    return ToothStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => ToothStatus.healthy,
    );
  }
}

class ToothRecord extends Equatable {
  const ToothRecord({
    required this.patientId,
    required this.toothNumber,
    required this.status,
    this.id = '',
    this.notes = '',
    this.updatedAt,
  });

  final String id;
  final String patientId;
  final int toothNumber;
  final ToothStatus status;
  final String notes;
  final DateTime? updatedAt;

  factory ToothRecord.fromJson(Map<String, dynamic> json) {
    return ToothRecord(
      id: json['id'] as String? ?? '',
      patientId: json['patient_id'] as String? ?? '',
      toothNumber: (json['tooth_number'] as num?)?.toInt() ?? 11,
      status: ToothStatus.fromCode(json['status'] as String?),
      notes: json['notes'] as String? ?? '',
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [patientId, toothNumber, status, notes];
}

enum TreatmentPlanStatus {
  draft('draft', 'Taslak', Color(0xFF64748B)),
  proposed('proposed', 'Onay Bekliyor', Color(0xFFD97706)),
  approved('approved', 'Onaylandı', Color(0xFF0284C7)),
  inProgress('in_progress', 'Devam Ediyor', Color(0xFF0F766E)),
  completed('completed', 'Tamamlandı', Color(0xFF059669)),
  cancelled('cancelled', 'İptal Edildi', Color(0xFFDC2626));

  const TreatmentPlanStatus(this.code, this.label, this.color);

  final String code;
  final String label;
  final Color color;

  static TreatmentPlanStatus fromCode(String? code) {
    return TreatmentPlanStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => TreatmentPlanStatus.proposed,
    );
  }
}

enum TreatmentItemStatus {
  pending('pending', 'Bekliyor', Color(0xFFD97706)),
  inProgress('in_progress', 'İşlemde', Color(0xFF0284C7)),
  completed('completed', 'Tamamlandı', Color(0xFF059669)),
  skipped('skipped', 'Atlandı', Color(0xFF64748B));

  const TreatmentItemStatus(this.code, this.label, this.color);

  final String code;
  final String label;
  final Color color;

  static TreatmentItemStatus fromCode(String? code) {
    return TreatmentItemStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => TreatmentItemStatus.pending,
    );
  }
}

class TreatmentItem extends Equatable {
  const TreatmentItem({
    required this.id,
    required this.planId,
    required this.procedureId,
    required this.procedureName,
    this.procedureCode = '',
    this.toothNumber,
    this.stepOrder = 1,
    this.unitPrice = 0,
    this.status = TreatmentItemStatus.pending,
    this.dentistNote = '',
    this.completedAt,
  });

  final String id;
  final String planId;
  final String procedureId;
  final String procedureName;
  final String procedureCode;
  final int? toothNumber;
  final int stepOrder;
  final double unitPrice;
  final TreatmentItemStatus status;
  final String dentistNote;
  final DateTime? completedAt;

  factory TreatmentItem.fromJson(Map<String, dynamic> json) {
    final procMap = json['procedures'] as Map<String, dynamic>?;
    return TreatmentItem(
      id: json['id'] as String? ?? '',
      planId: json['plan_id'] as String? ?? '',
      procedureId: json['procedure_id'] as String? ?? '',
      procedureName: procMap?['name'] as String? ?? 'İşlem',
      procedureCode: procMap?['code'] as String? ?? '',
      toothNumber: (json['tooth_number'] as num?)?.toInt(),
      stepOrder: (json['step_order'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      status: TreatmentItemStatus.fromCode(json['status'] as String?),
      dentistNote: json['dentist_note'] as String? ?? '',
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props =>
      [id, planId, procedureId, toothNumber, stepOrder, unitPrice, status];
}

class TreatmentPlan extends Equatable {
  const TreatmentPlan({
    required this.id,
    required this.patientId,
    required this.dentistId,
    required this.clinicId,
    required this.title,
    this.summary = '',
    this.patientName = '',
    this.dentistName = '',
    this.clinicName = '',
    this.status = TreatmentPlanStatus.proposed,
    this.totalCost = 0,
    this.completedItemsCount = 0,
    this.totalItemsCount = 0,
    this.items = const [],
    this.approvedAt,
    this.createdAt,
  });

  final String id;
  final String patientId;
  final String dentistId;
  final String clinicId;
  final String title;
  final String summary;
  final String patientName;
  final String dentistName;
  final String clinicName;
  final TreatmentPlanStatus status;
  final double totalCost;
  final int completedItemsCount;
  final int totalItemsCount;
  final List<TreatmentItem> items;
  final DateTime? approvedAt;
  final DateTime? createdAt;

  double get progress =>
      totalItemsCount <= 0 ? 0 : (completedItemsCount / totalItemsCount).clamp(0, 1);

  factory TreatmentPlan.fromJson(Map<String, dynamic> json) {
    final patientMap = json['patient'] as Map<String, dynamic>?;
    final dentistMap = json['dentist'] as Map<String, dynamic>?;
    final clinicMap = json['clinics'] as Map<String, dynamic>?;
    final rawItems = json['treatment_items'] as List<dynamic>? ?? const [];

    return TreatmentPlan(
      id: json['id'] as String? ?? '',
      patientId: json['patient_id'] as String? ?? '',
      dentistId: json['dentist_id'] as String? ?? '',
      clinicId: json['clinic_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      patientName: patientMap?['full_name'] as String? ?? '',
      dentistName: dentistMap?['full_name'] as String? ?? '',
      clinicName: clinicMap?['name'] as String? ?? '',
      status: TreatmentPlanStatus.fromCode(json['status'] as String?),
      totalCost: (json['total_cost'] as num?)?.toDouble() ?? 0,
      completedItemsCount: (json['completed_items_count'] as num?)?.toInt() ?? 0,
      totalItemsCount: (json['total_items_count'] as num?)?.toInt() ?? 0,
      items: rawItems
          .map((e) => TreatmentItem.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.stepOrder.compareTo(b.stepOrder)),
      approvedAt: json['approved_at'] != null
          ? DateTime.tryParse(json['approved_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        status,
        totalCost,
        completedItemsCount,
        totalItemsCount,
        items,
      ];
}
