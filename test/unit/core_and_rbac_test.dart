import 'package:dentaplan/core/constants/rbac_constants.dart';
import 'package:dentaplan/core/errors/app_exception.dart';
import 'package:dentaplan/core/router/app_router.dart';
import 'package:dentaplan/core/utils/formatters.dart';
import 'package:dentaplan/core/utils/validators.dart';
import 'package:dentaplan/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

UserProfile _makeUser({
  required String roleCode,
  Set<String> permissions = const {},
}) {
  return UserProfile(
    id: 'user-$roleCode',
    email: '$roleCode@test.com',
    fullName: 'Test $roleCode',
    roleId: 'role-$roleCode',
    roleCode: roleCode,
    roleName: AppRoleCode.displayName(roleCode),
    permissions: permissions,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  group('CorporateEmailRules & RBAC Role Detection', () {
    test('detects admin, dentist, secretary, and patient emails accurately', () {
      expect(
        CorporateEmailRules.detectRoleFromEmail('mudur@admin.dentaplan.com'),
        AppRoleCode.admin,
      );
      expect(
        CorporateEmailRules.detectRoleFromEmail('selin@dr.dentaplan.com'),
        AppRoleCode.dentist,
      );
      expect(
        CorporateEmailRules.detectRoleFromEmail('ayse@sekreter.dentaplan.com'),
        AppRoleCode.secretary,
      );
      expect(
        CorporateEmailRules.detectRoleFromEmail('pelin.ates@gmail.com'),
        AppRoleCode.patient,
      );
    });

    test('blocks reserved corporate domains on public patient registration', () {
      expect(
        Validators.patientRegistrationEmail('dr.yeni@dr.dentaplan.com'),
        isNotNull,
      );
      expect(
        Validators.patientRegistrationEmail('sek@sekreter.dentaplan.com'),
        isNotNull,
      );
      expect(
        Validators.patientRegistrationEmail('boss@admin.dentaplan.com'),
        isNotNull,
      );
      expect(
        Validators.patientRegistrationEmail('hasta@gmail.com'),
        isNull,
      );
    });

    test('builds sanitized corporate staff emails with Turkish char mapping', () {
      expect(
        CorporateEmailRules.buildStaffEmail('Çağrı Öztürk', AppRoleCode.dentist),
        'cagriozturk@dr.dentaplan.com',
      );
      expect(
        CorporateEmailRules.buildStaffEmail('Şule Yılmaz', AppRoleCode.secretary),
        'suleyilmaz@sekreter.dentaplan.com',
      );
    });
  });

  group('Validators', () {
    test('enforces strong password rules (8+ chars, uppercase, digit)', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('Ab12345'), isNotNull); // 7 chars
      expect(Validators.password('abcdefg1'), isNotNull); // no uppercase
      expect(Validators.password('Abcdefgh'), isNotNull); // no digit
      expect(Validators.password('Denta2026'), isNull);
    });

    test('validates email format and optional phone length', () {
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('pelin@dentaplan.com'), isNull);
      expect(Validators.phone(''), isNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone('05551234567'), isNull);
    });
  });

  group('RouteGuardHelper RBAC Authorization', () {
    final patient = _makeUser(roleCode: AppRoleCode.patient);
    final dentist = _makeUser(
      roleCode: AppRoleCode.dentist,
      permissions: const {AppPermissions.treatmentCreate},
    );
    final secretary = _makeUser(roleCode: AppRoleCode.secretary);
    final admin = _makeUser(
      roleCode: AppRoleCode.admin,
      permissions: const {
        AppPermissions.treatmentCreate,
        AppPermissions.userManageRoles,
      },
    );

    test('redirects unauthenticated users to /login for protected routes', () {
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/home', user: null),
        '/login',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/login', user: null),
        isNull,
      );
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/register', user: null),
        isNull,
      );
    });

    test('redirects authenticated users away from /login and /register', () {
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/login', user: patient),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/register', user: patient),
        '/home',
      );
    });

    test('restricts /admin/* exclusively to admin role', () {
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/admin/users',
          user: patient,
        ),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/admin/users',
          user: secretary,
        ),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/admin/users',
          user: admin,
        ),
        isNull,
      );
    });

    test('allows /clinic/analytics for admin and secretary only', () {
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/clinic/analytics',
          user: patient,
        ),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/clinic/analytics',
          user: dentist,
        ),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/clinic/analytics',
          user: secretary,
        ),
        isNull,
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/clinic/analytics',
          user: admin,
        ),
        isNull,
      );
    });

    test('guards /treatments/new by treatment:create permission', () {
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/treatments/new',
          user: patient,
        ),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/treatments/new',
          user: dentist,
        ),
        isNull,
      );
    });

    test('redirects patients away from staff-only /payments route', () {
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/payments', user: patient),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/payments',
          user: secretary,
        ),
        isNull,
      );
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/payments', user: dentist),
        '/home',
      );
    });

    test('redirects dentists away from removed /explore and /profile routes', () {
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/explore', user: dentist),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/profile', user: dentist),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/explore', user: patient),
        isNull,
      );
    });

    test('redirects secretaries to their 2-page workspace (/home & /payments)', () {
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/home', user: secretary),
        isNull,
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/payments',
          user: secretary,
        ),
        isNull,
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/explore',
          user: secretary,
        ),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/treatments',
          user: secretary,
        ),
        '/home',
      );
    });

    test('restricts admins to their 3-tab management workspace (/home, /admin/users, /admin/tariff)', () {
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/home', user: admin),
        isNull,
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/admin/users',
          user: admin,
        ),
        isNull,
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/admin/tariff',
          user: admin,
        ),
        isNull,
      );
      expect(
        RouteGuardHelper.evaluateRedirect(
          location: '/admin/tariff',
          user: secretary,
        ),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/explore', user: admin),
        '/home',
      );
      expect(
        RouteGuardHelper.evaluateRedirect(location: '/profile', user: admin),
        '/home',
      );
    });
  });

  group('Domain Models, Formatters & ErrorMapper', () {
    test('calculates PaymentPlan remainingAmount and progress accurately', () {
      const plan = PaymentPlan(
        id: 'pp-1',
        treatmentPlanId: 'tp-1',
        patientId: 'u-1',
        totalAmount: 7500,
        paidAmount: 2500,
        installmentCount: 3,
      );
      expect(plan.remainingAmount, 5000);
      expect(plan.progress, closeTo(1 / 3, 0.001));
    });

    test('parses AppNotification JSON cleanly', () {
      final n = AppNotification.fromJson({
        'id': 'n-1',
        'user_id': 'u-1',
        'type': 'appointment',
        'title': 'Randevunuz Onaylandı',
        'body': 'Dr. Selin Demir randevunuzu onayladı.',
        'related_entity_id': 'a-1',
        'is_read': false,
        'created_at': '2026-12-24T12:00:00Z',
      });
      expect(n.title, 'Randevunuz Onaylandı');
      expect(n.relatedEntityId, 'a-1');
      expect(n.isRead, isFalse);
    });

    test('maps Supabase Auth & PostgREST errors to friendly Turkish messages', () {
      final samePw = ErrorMapper.from(
        const AuthException('New password should be different from the old password'),
      );
      expect(samePw.message, contains('eski şifrenizle aynı olamaz'));

      final badCreds = ErrorMapper.from(
        const AuthException('Invalid login credentials'),
      );
      expect(badCreds.message, contains('E-posta veya şifre hatalı'));

      final rlsErr = ErrorMapper.from(
        const PostgrestException(message: 'permission denied', code: '42501'),
      );
      expect(rlsErr, isA<PermissionDeniedException>());

      final dupErr = ErrorMapper.from(
        const PostgrestException(message: 'duplicate key', code: '23505'),
      );
      expect(dupErr, isA<DuplicateRecordException>());
    });

    test('formats Turkish currency and handles null dates gracefully', () {
      expect(AppFormatters.currency(6500), contains('6.500'));
      expect(AppFormatters.date(null), '—');
    });

    test('evaluates 1-hour missed appointment window consistently', () {
      final now = DateTime.now();
      final withinHour = Appointment(
        id: 'a-1',
        patientId: 'p-1',
        dentistId: 'd-1',
        clinicId: 'c-1',
        scheduledAt: now.subtract(const Duration(minutes: 30)),
        status: AppointmentStatus.confirmed,
      );
      final pastHour = Appointment(
        id: 'a-2',
        patientId: 'p-1',
        dentistId: 'd-1',
        clinicId: 'c-1',
        scheduledAt: now.subtract(const Duration(minutes: 75)),
        status: AppointmentStatus.requested,
      );
      final completedPast = Appointment(
        id: 'a-3',
        patientId: 'p-1',
        dentistId: 'd-1',
        clinicId: 'c-1',
        scheduledAt: now.subtract(const Duration(hours: 3)),
        status: AppointmentStatus.completed,
      );

      expect(withinHour.isMissedWindow, isFalse);
      expect(pastHour.isMissedWindow, isTrue);
      expect(completedPast.isMissedWindow, isFalse);
    });
  });
}
