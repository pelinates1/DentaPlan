import '../core/errors/app_exception.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';

class ClinicRepository {
  const ClinicRepository(this._service);

  final SupabaseService _service;

  Future<List<Clinic>> fetchClinics() async {
    try {
      final rows = await _service.client
          .from('clinics')
          .select()
          .eq('is_active', true)
          .order('name');
      return (rows as List)
          .map((e) => Clinic.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<List<DentistProfile>> fetchDentists({
    String? search,
    String? specialty,
  }) async {
    try {
      final rows = await _service.client
          .from('dentist_profiles')
          .select(
            '*, users!inner(id, full_name, email, phone, avatar_url, status), clinics(id, name, city)',
          )
          .eq('is_accepting_patients', true)
          .eq('users.status', 'active')
          .order('rating_avg', ascending: false);

      var list = (rows as List)
          .map((e) => DentistProfile.fromJson(e as Map<String, dynamic>))
          .toList();

      if (specialty != null && specialty.isNotEmpty && specialty != 'Tümü') {
        list = list.where((d) => d.specialty == specialty).toList();
      }
      if (search != null && search.trim().isNotEmpty) {
        final q = search.trim().toLowerCase();
        list = list
            .where(
              (d) =>
                  d.fullName.toLowerCase().contains(q) ||
                  d.specialty.toLowerCase().contains(q) ||
                  d.clinicName.toLowerCase().contains(q),
            )
            .toList();
      }
      return list;
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<DentistProfile> fetchDentistById(String userId) async {
    try {
      final data = await _service.client
          .from('dentist_profiles')
          .select('*, users!user_id(id, full_name, email, phone, avatar_url), clinics(id, name, city)')
          .eq('user_id', userId)
          .single();
      return DentistProfile.fromJson(data);
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<List<TreatmentCategory>> fetchCategories() async {
    try {
      final rows = await _service.client
          .from('treatment_categories')
          .select()
          .eq('is_active', true)
          .order('name');
      return (rows as List)
          .map((e) => TreatmentCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<List<DentalProcedure>> fetchProcedures({String? categoryId}) async {
    try {
      var query = _service.client
          .from('procedures')
          .select('*, treatment_categories(name)')
          .eq('is_active', true);
      if (categoryId != null && categoryId.isNotEmpty) {
        query = query.eq('category_id', categoryId);
      }
      final rows = await query.order('code');
      return (rows as List)
          .map((e) => DentalProcedure.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }

  Future<Map<String, Map<String, int>>> fetchPopularityCounts() async {
    try {
      final data = await _service.client.rpc('get_popularity_counts');
      if (data is Map<String, dynamic>) {
        final rawDocs =
            (data['doctor_visits'] as Map<String, dynamic>?) ?? const {};
        final rawClinics =
            (data['clinic_visits'] as Map<String, dynamic>?) ?? const {};
        return {
          'doctors': rawDocs.map((k, v) => MapEntry(k, (v as num).toInt())),
          'clinics': rawClinics.map((k, v) => MapEntry(k, (v as num).toInt())),
        };
      }
      return const {'doctors': {}, 'clinics': {}};
    } catch (_) {
      return const {'doctors': {}, 'clinics': {}};
    }
  }

  Future<List<UserProfile>> fetchPatients() async {
    try {
      final rows = await _service.client
          .from('users')
          .select('*, roles!inner(id, code, name)')
          .eq('roles.code', 'patient')
          .eq('status', 'active')
          .order('full_name');
      return (rows as List)
          .map((e) => UserProfile.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.from(e);
    }
  }
}
