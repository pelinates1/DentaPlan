/// Multi-role RBAC role codes matching `public.roles.code`.
class AppRoleCode {
  AppRoleCode._();

  static const String admin = 'admin';
  static const String secretary = 'secretary';
  static const String dentist = 'dentist';
  static const String patient = 'patient';

  static const List<String> all = [
    admin,
    secretary,
    dentist,
    patient,
  ];

  static String displayName(String code) {
    switch (code) {
      case admin:
        return 'Klinik Müdürü';
      case secretary:
        return 'Sekreter';
      case dentist:
        return 'Diş Hekimi';
      case patient:
      default:
        return 'Hasta';
    }
  }
}

/// Corporate e-mail domain rules for instant role recognition on Login
/// and preventing unauthorized staff sign-ups on the public Patient Register screen.
class CorporateEmailRules {
  CorporateEmailRules._();

  static const String adminDomain = '@admin.dentaplan.com';
  static const String dentistDomain = '@dr.dentaplan.com';
  static const String secretaryDomain = '@sekreter.dentaplan.com';

  static String detectRoleFromEmail(String email) {
    final normalized = email.trim().toLowerCase();
    if (normalized.endsWith(adminDomain)) return AppRoleCode.admin;
    if (normalized.endsWith(dentistDomain)) return AppRoleCode.dentist;
    if (normalized.endsWith(secretaryDomain)) return AppRoleCode.secretary;
    return AppRoleCode.patient;
  }

  static bool isReservedCorporateEmail(String email) {
    final normalized = email.trim().toLowerCase();
    return normalized.endsWith(adminDomain) ||
        normalized.endsWith(dentistDomain) ||
        normalized.endsWith(secretaryDomain);
  }

  static String domainForStaffRole(String roleCode) {
    switch (roleCode) {
      case AppRoleCode.dentist:
        return dentistDomain;
      case AppRoleCode.secretary:
        return secretaryDomain;
      case AppRoleCode.admin:
        return adminDomain;
      default:
        return '';
    }
  }

  static String buildStaffEmail(String username, String roleCode) {
    final cleaned = username
        .trim()
        .toLowerCase()
        .replaceAll('ç', 'c')
        .replaceAll('ğ', 'g')
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ş', 's')
        .replaceAll('ü', 'u')
        .replaceAll(RegExp(r'[^a-z0-9._-]'), '');
    if (cleaned.isEmpty) return '';
    return '$cleaned${domainForStaffRole(roleCode)}';
  }
}

/// Granular permission codes matching `public.permissions.code`.
class AppPermissions {
  AppPermissions._();

  static const String clinicRead = 'clinic:read';
  static const String clinicManage = 'clinic:manage';
  static const String odontogramRead = 'odontogram:read';
  static const String odontogramUpdate = 'odontogram:update';
  static const String treatmentRead = 'treatment:read';
  static const String treatmentCreate = 'treatment:create';
  static const String treatmentUpdate = 'treatment:update';
  static const String treatmentApprove = 'treatment:approve';
  static const String appointmentRead = 'appointment:read';
  static const String appointmentCreate = 'appointment:create';
  static const String appointmentManage = 'appointment:manage';
  static const String sessionWriteNote = 'session:write_note';
  static const String paymentRead = 'payment:read';
  static const String paymentRecord = 'payment:record';
  static const String reviewCreate = 'review:create';
  static const String analyticsRead = 'analytics:read';
  static const String auditRead = 'audit:read';
  static const String userManageRoles = 'user:manage_roles';
}
