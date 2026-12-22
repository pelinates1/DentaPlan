import 'package:equatable/equatable.dart';
import '../core/constants/rbac_constants.dart';

class AppRole extends Equatable {
  const AppRole({
    required this.id,
    required this.code,
    required this.name,
    this.description = '',
    this.priority = 0,
  });

  final String id;
  final String code;
  final String name;
  final String description;
  final int priority;

  factory AppRole.fromJson(Map<String, dynamic> json) {
    return AppRole(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? AppRoleCode.patient,
      name: json['name'] as String? ?? 'Hasta',
      description: json['description'] as String? ?? '',
      priority: (json['priority'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'description': description,
        'priority': priority,
      };

  @override
  List<Object?> get props => [id, code, name, description, priority];
}

class AppPermission extends Equatable {
  const AppPermission({
    required this.id,
    required this.code,
    required this.module,
    this.description = '',
  });

  final String id;
  final String code;
  final String module;
  final String description;

  factory AppPermission.fromJson(Map<String, dynamic> json) {
    return AppPermission(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      module: json['module'] as String? ?? '',
      description: json['description'] as String? ?? '',
    );
  }

  @override
  List<Object?> get props => [id, code, module, description];
}

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.roleId,
    required this.roleCode,
    required this.roleName,
    this.phone = '',
    this.avatarUrl = '',
    this.clinicId,
    this.status = 'active',
    this.permissions = const {},
    this.createdAt,
  });

  final String id;
  final String email;
  final String fullName;
  final String roleId;
  final String roleCode;
  final String roleName;
  final String phone;
  final String avatarUrl;
  final String? clinicId;
  final String status;
  final Set<String> permissions;
  final DateTime? createdAt;

  bool get isAdmin => roleCode == AppRoleCode.admin;
  bool get isSecretary => roleCode == AppRoleCode.secretary;
  bool get isDentist => roleCode == AppRoleCode.dentist;
  bool get isPatient => roleCode == AppRoleCode.patient;
  bool get isActive => status == 'active';
  bool get isBanned => status == 'banned';

  bool hasPermission(String code) {
    if (!isActive) return false;
    if (isAdmin) return true;
    return permissions.contains(code);
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final roleMap = json['roles'] as Map<String, dynamic>?;
    final roleCode =
        roleMap?['code'] as String? ?? json['role_code'] as String? ?? AppRoleCode.patient;
    final roleName =
        roleMap?['name'] as String? ?? AppRoleCode.displayName(roleCode);

    final perms = <String>{};
    final rpList = roleMap?['role_permissions'] as List<dynamic>?;
    if (rpList != null) {
      for (final item in rpList) {
        final permMap = (item as Map<String, dynamic>)['permissions']
            as Map<String, dynamic>?;
        final code = permMap?['code'] as String?;
        if (code != null && code.isNotEmpty) perms.add(code);
      }
    }

    return UserProfile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      fullName: json['full_name'] as String? ?? 'Kullanıcı',
      roleId: json['role_id'] as String? ?? roleMap?['id'] as String? ?? '',
      roleCode: roleCode,
      roleName: roleName,
      phone: json['phone'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      clinicId: json['clinic_id'] as String?,
      status: json['status'] as String? ?? 'active',
      permissions: perms,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? avatarUrl,
    String? roleId,
    String? roleCode,
    String? roleName,
    String? status,
    String? clinicId,
    Set<String>? permissions,
  }) {
    return UserProfile(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      roleId: roleId ?? this.roleId,
      roleCode: roleCode ?? this.roleCode,
      roleName: roleName ?? this.roleName,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      clinicId: clinicId ?? this.clinicId,
      status: status ?? this.status,
      permissions: permissions ?? this.permissions,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        email,
        fullName,
        roleId,
        roleCode,
        status,
        phone,
        clinicId,
        permissions,
      ];
}

class PatientMedicalProfile extends Equatable {
  const PatientMedicalProfile({
    required this.userId,
    this.birthDate,
    this.bloodType = '',
    this.allergies = '',
    this.chronicConditions = '',
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
    this.notes = '',
  });

  final String userId;
  final DateTime? birthDate;
  final String bloodType;
  final String allergies;
  final String chronicConditions;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final String notes;

  factory PatientMedicalProfile.fromJson(Map<String, dynamic> json) {
    return PatientMedicalProfile(
      userId: json['user_id'] as String? ?? '',
      birthDate: json['birth_date'] != null
          ? DateTime.tryParse(json['birth_date'] as String)
          : null,
      bloodType: json['blood_type'] as String? ?? '',
      allergies: json['allergies'] as String? ?? '',
      chronicConditions: json['chronic_conditions'] as String? ?? '',
      emergencyContactName: json['emergency_contact_name'] as String? ?? '',
      emergencyContactPhone: json['emergency_contact_phone'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> toUpdateJson() => {
        'birth_date': birthDate?.toIso8601String().split('T').first,
        'blood_type': bloodType,
        'allergies': allergies,
        'chronic_conditions': chronicConditions,
        'emergency_contact_name': emergencyContactName,
        'emergency_contact_phone': emergencyContactPhone,
        'notes': notes,
      };

  @override
  List<Object?> get props => [
        userId,
        birthDate,
        bloodType,
        allergies,
        chronicConditions,
        emergencyContactName,
        emergencyContactPhone,
        notes,
      ];
}

class DentistProfile extends Equatable {
  const DentistProfile({
    required this.userId,
    required this.fullName,
    this.email = '',
    this.phone = '',
    this.avatarUrl = '',
    this.clinicId,
    this.clinicName = '',
    this.clinicCity = '',
    this.specialty = 'Genel Diş Hekimliği',
    this.licenseNumber,
    this.bio = '',
    this.experienceYears = 1,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.workingDays = 'Pazartesi - Cuma',
    this.isAcceptingPatients = true,
  });

  final String userId;
  final String fullName;
  final String email;
  final String phone;
  final String avatarUrl;
  final String? clinicId;
  final String clinicName;
  final String clinicCity;
  final String specialty;
  final String? licenseNumber;
  final String bio;
  final int experienceYears;
  final double ratingAvg;
  final int ratingCount;
  final String workingDays;
  final bool isAcceptingPatients;

  factory DentistProfile.fromJson(Map<String, dynamic> json) {
    final userMap = json['users'] as Map<String, dynamic>?;
    final clinicMap = json['clinics'] as Map<String, dynamic>?;
    return DentistProfile(
      userId: json['user_id'] as String? ?? userMap?['id'] as String? ?? '',
      fullName: userMap?['full_name'] as String? ?? 'Diş Hekimi',
      email: userMap?['email'] as String? ?? '',
      phone: userMap?['phone'] as String? ?? '',
      avatarUrl: userMap?['avatar_url'] as String? ?? '',
      clinicId: json['clinic_id'] as String? ?? clinicMap?['id'] as String?,
      clinicName: clinicMap?['name'] as String? ?? '',
      clinicCity: clinicMap?['city'] as String? ?? '',
      specialty: json['specialty'] as String? ?? 'Genel Diş Hekimliği',
      licenseNumber: json['license_number'] as String?,
      bio: json['bio'] as String? ?? '',
      experienceYears: (json['experience_years'] as num?)?.toInt() ?? 1,
      ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
      workingDays: json['working_days'] as String? ?? 'Pazartesi - Cuma',
      isAcceptingPatients: json['is_accepting_patients'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [
        userId,
        fullName,
        clinicId,
        specialty,
        experienceYears,
        ratingAvg,
        ratingCount,
      ];
}
