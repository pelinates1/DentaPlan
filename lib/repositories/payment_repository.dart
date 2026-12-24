import '../core/errors/app_exception.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';

class PaymentRepository {
  const PaymentRepository(this._service);

  final SupabaseService _service;

  Future<List<PaymentPlan>> fetchPaymentPlans() async {
    try {
      final rows = await _service.client
          .from('payment_plans')
          .select(
            '*, treatment_plans(title), patient:users!patient_id(full_name), payment_installments(*)',
          )
          .order('created_at', ascending: false);
      return (rows as List)
          .map((e) => PaymentPlan.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<String> createPaymentPlanForTreatment({
    required String treatmentPlanId,
    required int installmentCount,
  }) async {
    try {
      final result = await _service.client.rpc(
        'create_payment_plan_for_treatment',
        params: {
          'p_treatment_plan_id': treatmentPlanId,
          'p_installment_count': installmentCount,
        },
      );
      return result?.toString() ?? '';
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> recordInstallmentPayment({
    required String installmentId,
    required PaymentMethod method,
  }) async {
    try {
      await _service.client.rpc(
        'record_installment_payment',
        params: {
          'p_installment_id': installmentId,
          'p_method': method.code,
        },
      );
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }
}
