import '../core/errors/app_exception.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';

class StaffMember {
  const StaffMember({
    required this.id,
    required this.fullName,
    required this.email,
    required this.roleCode,
    required this.roleName,
    required this.status,
    this.clinicId,
    this.clinicName = '',
    this.specialty = '',
    this.experienceYears = 0,
  });

  final String id;
  final String fullName;
  final String email;
  final String roleCode;
  final String roleName;
  final String status;
  final String? clinicId;
  final String clinicName;
  final String specialty;
  final int experienceYears;

  bool get isActive => status == 'active';
  bool get isDentist => roleCode == 'dentist';
  bool get isSecretary => roleCode == 'secretary';

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    final roleMap = json['roles'] as Map<String, dynamic>?;
    final clinicMap = json['clinics'] as Map<String, dynamic>?;
    final rawDentist = json['dentist_profiles'];
    Map<String, dynamic>? dentistMap;
    if (rawDentist is Map<String, dynamic>) {
      dentistMap = rawDentist;
    } else if (rawDentist is List && rawDentist.isNotEmpty) {
      dentistMap = rawDentist.first as Map<String, dynamic>?;
    }

    return StaffMember(
      id: json['id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      roleCode: roleMap?['code'] as String? ?? '',
      roleName: roleMap?['name'] as String? ?? '',
      status: json['status'] as String? ?? 'active',
      clinicId: json['clinic_id'] as String?,
      clinicName: clinicMap?['name'] as String? ?? '',
      specialty: dentistMap?['specialty'] as String? ?? '',
      experienceYears: (dentistMap?['experience_years'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminRepository {
  const AdminRepository(this._service);

  final SupabaseService _service;

  Future<ClinicAnalyticsSummary> fetchClinicAnalytics() async {
    try {
      final data = await _service.client.rpc('get_clinic_analytics');
      if (data is Map<String, dynamic>) {
        return ClinicAnalyticsSummary.fromJson(data);
      }
      return const ClinicAnalyticsSummary();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  /// Fetches last 7 days of audit logs (newest first).
  Future<List<AuditLog>> fetchWeeklyAuditLogs() async {
    try {
      final since =
          DateTime.now().subtract(const Duration(days: 7)).toUtc().toIso8601String();
      final rows = await _service.client
          .from('audit_logs')
          .select('*, actor:users!actor_id(full_name)')
          .gte('created_at', since)
          .order('created_at', ascending: false)
          .limit(40);
      return (rows as List)
          .map((e) => AuditLog.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  /// Fetches all dentists and secretaries (both active and passive).
  Future<List<StaffMember>> fetchStaffMembers() async {
    try {
      final rows = await _service.client
          .from('users')
          .select(
            'id, full_name, email, status, clinic_id, roles!inner(code, name), clinics(name), dentist_profiles(specialty, experience_years)',
          )
          .inFilter('roles.code', ['dentist', 'secretary'])
          .order('full_name');
      return (rows as List)
          .map((e) => StaffMember.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<String> createStaffAccount({
    required String fullName,
    required String email,
    required String password,
    required String roleCode,
    String? clinicId,
    String specialty = 'Genel Diş Hekimliği',
    int experienceYears = 1,
  }) async {
    try {
      final res = await _service.client.rpc(
        'admin_create_staff_account',
        params: {
          'p_full_name': fullName.trim(),
          'p_email': email.trim().toLowerCase(),
          'p_password': password,
          'p_role_code': roleCode,
          'p_clinic_id': clinicId,
          'p_specialty': specialty.trim(),
          'p_experience': experienceYears,
        },
      );
      return res?.toString() ?? '';
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> updateStaffStatus({
    required String userId,
    required bool activate,
  }) async {
    try {
      await _service.client.rpc(
        'admin_update_user_status',
        params: {
          'target_user_id': userId,
          'new_status': activate ? 'active' : 'suspended',
          'reason': activate
              ? 'Klinik Müdürü tarafından aktif edildi'
              : 'Klinik Müdürü tarafından pasife alındı',
        },
      );
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> deleteStaff({required String userId}) async {
    try {
      await _service.client.rpc(
        'admin_delete_staff',
        params: {'target_user_id': userId},
      );
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> updateProcedurePrice({
    required String procedureId,
    required double newPrice,
  }) async {
    try {
      await _service.client.rpc(
        'admin_update_procedure_price',
        params: {
          'p_procedure_id': procedureId,
          'p_new_price': newPrice,
        },
      );
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<String> createProcedure({
    required String categoryId,
    required String name,
    required double price,
    int estimatedMinutes = 30,
  }) async {
    try {
      final res = await _service.client.rpc(
        'admin_create_procedure',
        params: {
          'p_category_id': categoryId,
          'p_name': name.trim(),
          'p_price': price,
          'p_minutes': estimatedMinutes,
        },
      );
      return res?.toString() ?? '';
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<void> deleteProcedure({required String procedureId}) async {
    try {
      await _service.client.rpc(
        'admin_delete_procedure',
        params: {'p_procedure_id': procedureId},
      );
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }
}
