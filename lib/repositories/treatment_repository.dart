import '../core/errors/app_exception.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';

class TreatmentRepository {
  const TreatmentRepository(this._service);

  final SupabaseService _service;

  // --- Odontogram (FDI Tooth Records) ---
  Future<Map<int, ToothRecord>> fetchToothChart(String patientId) async {
    try {
      final rows = await _service.client
          .from('tooth_records')
          .select()
          .eq('patient_id', patientId);
      final map = <int, ToothRecord>{};
      for (final row in rows as List) {
        final record = ToothRecord.fromJson(row as Map<String, dynamic>);
        map[record.toothNumber] = record;
      }
      return map;
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> upsertToothRecord({
    required String patientId,
    required int toothNumber,
    required ToothStatus status,
    String notes = '',
  }) async {
    final uid = _service.currentAuthUser?.id;
    try {
      await _service.client.from('tooth_records').upsert(
        {
          'patient_id': patientId,
          'tooth_number': toothNumber,
          'status': status.code,
          'notes': notes.trim(),
          'updated_by': uid,
          'updated_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'patient_id,tooth_number',
      );
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  // --- Treatment Plans & Items ---
  Future<List<TreatmentPlan>> fetchTreatmentPlans({String? statusFilter}) async {
    try {
      var query = _service.client.from('treatment_plans').select(
            '*, patient:users!patient_id(full_name), dentist:users!dentist_id(full_name), clinics(name), treatment_items(*, procedures(name, code))',
          );
      if (statusFilter != null && statusFilter.isNotEmpty && statusFilter != 'all') {
        query = query.eq('status', statusFilter);
      }
      final rows = await query.order('created_at', ascending: false);
      return (rows as List)
          .map((e) => TreatmentPlan.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<TreatmentPlan> fetchTreatmentPlanDetail(String planId) async {
    try {
      final data = await _service.client
          .from('treatment_plans')
          .select(
            '*, patient:users!patient_id(full_name), dentist:users!dentist_id(full_name), clinics(name), treatment_items(*, procedures(name, code))',
          )
          .eq('id', planId)
          .single();
      return TreatmentPlan.fromJson(data);
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<String> createTreatmentPlan({
    required String patientId,
    required String clinicId,
    required String title,
    required String summary,
    required List<Map<String, dynamic>> items,
  }) async {
    final dentistId = _service.currentAuthUser?.id;
    if (dentistId == null) throw const AuthAppException('Oturum açık değil.');
    try {
      final plan = await _service.client
          .from('treatment_plans')
          .insert({
            'patient_id': patientId,
            'dentist_id': dentistId,
            'clinic_id': clinicId,
            'title': title.trim(),
            'summary': summary.trim(),
            'status': 'proposed',
          })
          .select('id')
          .single();

      final planId = plan['id'] as String;
      final itemRows = <Map<String, dynamic>>[];
      for (var i = 0; i < items.length; i++) {
        itemRows.add({
          'plan_id': planId,
          'procedure_id': items[i]['procedure_id'],
          'tooth_number': items[i]['tooth_number'],
          'step_order': i + 1,
          'unit_price': items[i]['unit_price'],
          'dentist_note': items[i]['dentist_note'] ?? '',
          'status': 'pending',
        });
      }
      if (itemRows.isNotEmpty) {
        await _service.client.from('treatment_items').insert(itemRows);
      }

      // Notify the patient about the proposed plan
      await _service.client.from('notifications').insert({
        'user_id': patientId,
        'type': 'treatment_plan',
        'title': 'Yeni Tedavi Planı Önerildi',
        'body': '"$title" başlıklı tedavi planınız onayınızı bekliyor.',
        'related_entity_id': planId,
      });

      return planId;
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> approveTreatmentPlan({
    required String planId,
    required int installmentCount,
  }) async {
    try {
      await _service.client.rpc(
        'approve_treatment_plan',
        params: {
          'p_plan_id': planId,
          'p_installment_count': installmentCount,
        },
      );
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> cancelTreatmentPlan(String planId) async {
    try {
      await _service.client
          .from('treatment_plans')
          .update({'status': 'cancelled'}).eq('id', planId);
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> completeTreatmentItem({
    required String itemId,
    ToothStatus? newToothStatus,
  }) async {
    try {
      await _service.client.rpc(
        'complete_treatment_item',
        params: {
          'p_item_id': itemId,
          'p_tooth_status': newToothStatus?.code,
        },
      );
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }
}
