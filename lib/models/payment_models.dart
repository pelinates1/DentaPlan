import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

enum PaymentMethod {
  cash('cash', 'Nakit'),
  card('card', 'Kredi / Banka Kartı'),
  bankTransfer('bank_transfer', 'Havale / EFT'),
  online('online', 'Online Ödeme');

  const PaymentMethod(this.code, this.label);
  final String code;
  final String label;

  static PaymentMethod? fromCode(String? code) {
    if (code == null) return null;
    for (final m in PaymentMethod.values) {
      if (m.code == code) return m;
    }
    return null;
  }
}

enum InstallmentStatus {
  pending('pending', 'Bekliyor', Color(0xFFD97706)),
  paid('paid', 'Ödendi', Color(0xFF059669)),
  overdue('overdue', 'Gecikti', Color(0xFFDC2626));

  const InstallmentStatus(this.code, this.label, this.color);
  final String code;
  final String label;
  final Color color;

  static InstallmentStatus fromCode(String? code) {
    return InstallmentStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => InstallmentStatus.pending,
    );
  }
}

class PaymentInstallment extends Equatable {
  const PaymentInstallment({
    required this.id,
    required this.paymentPlanId,
    required this.installmentNumber,
    required this.dueDate,
    required this.amount,
    this.paidAmount = 0,
    this.paymentMethod,
    this.status = InstallmentStatus.pending,
    this.paidAt,
  });

  final String id;
  final String paymentPlanId;
  final int installmentNumber;
  final DateTime dueDate;
  final double amount;
  final double paidAmount;
  final PaymentMethod? paymentMethod;
  final InstallmentStatus status;
  final DateTime? paidAt;

  bool get isOverdue =>
      status == InstallmentStatus.pending &&
      dueDate.isBefore(DateTime.now().subtract(const Duration(days: 1)));

  factory PaymentInstallment.fromJson(Map<String, dynamic> json) {
    return PaymentInstallment(
      id: json['id'] as String? ?? '',
      paymentPlanId: json['payment_plan_id'] as String? ?? '',
      installmentNumber: (json['installment_number'] as num?)?.toInt() ?? 1,
      dueDate:
          DateTime.tryParse(json['due_date'] as String? ?? '') ?? DateTime.now(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0,
      paymentMethod: PaymentMethod.fromCode(json['payment_method'] as String?),
      status: InstallmentStatus.fromCode(json['status'] as String?),
      paidAt: json['paid_at'] != null
          ? DateTime.tryParse(json['paid_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, installmentNumber, amount, status, paidAt];
}

class PaymentPlan extends Equatable {
  const PaymentPlan({
    required this.id,
    required this.treatmentPlanId,
    required this.patientId,
    required this.totalAmount,
    this.clinicId = '',
    this.paidAmount = 0,
    this.installmentCount = 1,
    this.status = 'active',
    this.treatmentTitle = '',
    this.patientName = '',
    this.installments = const [],
  });

  final String id;
  final String treatmentPlanId;
  final String patientId;
  final String clinicId;
  final double totalAmount;
  final double paidAmount;
  final int installmentCount;
  final String status;
  final String treatmentTitle;
  final String patientName;
  final List<PaymentInstallment> installments;

  double get remainingAmount => (totalAmount - paidAmount).clamp(0, totalAmount);
  double get progress =>
      totalAmount <= 0 ? 1 : (paidAmount / totalAmount).clamp(0, 1);

  factory PaymentPlan.fromJson(Map<String, dynamic> json) {
    final tpMap = json['treatment_plans'] as Map<String, dynamic>?;
    final patientMap = json['patient'] as Map<String, dynamic>?;
    final rawInst = json['payment_installments'] as List<dynamic>? ?? const [];

    return PaymentPlan(
      id: json['id'] as String? ?? '',
      treatmentPlanId: json['treatment_plan_id'] as String? ?? '',
      patientId: json['patient_id'] as String? ?? '',
      clinicId: json['clinic_id'] as String? ?? '',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0,
      installmentCount: (json['installment_count'] as num?)?.toInt() ?? 1,
      status: json['status'] as String? ?? 'active',
      treatmentTitle: tpMap?['title'] as String? ?? 'Tedavi Planı',
      patientName: patientMap?['full_name'] as String? ?? '',
      installments: rawInst
          .map((e) => PaymentInstallment.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.installmentNumber.compareTo(b.installmentNumber)),
    );
  }

  @override
  List<Object?> get props =>
      [id, totalAmount, paidAmount, status, installments];
}
