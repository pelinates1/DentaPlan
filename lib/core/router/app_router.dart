import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/user_models.dart';
import '../../providers/app_providers.dart';
import '../../screens/admin/admin_reports_screen.dart';
import '../../screens/admin/admin_staff_screen.dart';
import '../../screens/admin/admin_tariff_screen.dart';
import '../../screens/appointments/book_appointment_screen.dart';
import '../../screens/appointments/dentist_appointments_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/auth/splash_screen.dart';
import '../../screens/dashboard/dashboard_screen.dart';
import '../../screens/explore/explore_screen.dart';
import '../../screens/notifications/notifications_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/secretary/secretary_appointments_screen.dart';
import '../../screens/secretary/secretary_payments_screen.dart';
import '../../screens/treatments/dentist_treatments_screen.dart';
import '../../screens/treatments/tooth_chart_screen.dart';
import '../../screens/treatments/treatment_plans_screen.dart';
import '../../widgets/responsive_scaffold.dart';
import '../constants/rbac_constants.dart';

/// Pure, testable route authorization helper used by GoRouter.
class RouteGuardHelper {
  RouteGuardHelper._();

  static const Set<String> publicRoutes = {'/splash', '/login', '/register'};

  static String? evaluateRedirect({
    required String location,
    required UserProfile? user,
  }) {
    final isPublic = publicRoutes.contains(location);
    if (user == null) {
      return isPublic ? null : '/login';
    }

    if (location == '/login' || location == '/register') {
      return '/home';
    }

    if (location.startsWith('/admin/') && !user.isAdmin) {
      return '/home';
    }

    if (location.startsWith('/clinic/analytics') &&
        !(user.isAdmin || user.isSecretary)) {
      return '/home';
    }

    if (location == '/treatments/new' &&
        !user.hasPermission(AppPermissions.treatmentCreate)) {
      return '/home';
    }

    if (location.startsWith('/payments') &&
        (user.isPatient || user.isDentist)) {
      return '/home';
    }

    if ((location == '/explore' ||
            location == '/profile' ||
            location == '/notifications') &&
        user.isDentist) {
      return '/home';
    }

    if ((location == '/explore' ||
            location.startsWith('/appointments') ||
            location.startsWith('/treatments') ||
            location == '/profile' ||
            location == '/notifications') &&
        user.isSecretary) {
      return '/home';
    }

    if ((location == '/explore' ||
            location.startsWith('/appointments') ||
            location.startsWith('/treatments') ||
            location.startsWith('/payments') ||
            location == '/profile' ||
            location == '/notifications') &&
        user.isAdmin) {
      return '/home';
    }

    return null;
  }
}

class _RouterRefreshListenable extends ChangeNotifier {
  void trigger() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _RouterRefreshListenable();
  ref.listen<AsyncValue<UserProfile?>>(
    currentUserProvider,
    (_, _) => refreshListenable.trigger(),
  );
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final userAsync = ref.read(currentUserProvider);
      if (userAsync.isLoading && !userAsync.hasValue) return null;
      return RouteGuardHelper.evaluateRedirect(
        location: state.matchedLocation,
        user: userAsync.valueOrNull,
      );
    },
    routes: [
      // S01, S02, S03 — Auth
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const RegisterScreen(),
      ),

      // Main App Shell with Glowing Ice-Blue Bottom Dock (Ana Sayfa Centered)
      ShellRoute(
        builder: (context, state, child) => ResponsiveScaffold(
          currentPath: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const _RoleAwareHomeRoute(),
          ),
          GoRoute(
            path: '/explore',
            builder: (_, _) => const ExploreScreen(),
          ),
          GoRoute(
            path: '/appointments',
            builder: (_, state) => _RoleAwareAppointmentsRoute(
              initialClinicId: state.uri.queryParameters['clinicId'],
              initialDentistId: state.uri.queryParameters['dentistId'],
            ),
          ),
          GoRoute(
            path: '/treatments',
            builder: (_, state) => _RoleAwareTreatmentsRoute(
              initialPatientId: state.uri.queryParameters['patientId'],
            ),
          ),
          GoRoute(
            path: '/payments',
            builder: (_, _) => const SecretaryPaymentsScreen(),
          ),
          GoRoute(
            path: '/clinic/analytics',
            builder: (_, _) => const AdminReportsScreen(),
          ),
          GoRoute(
            path: '/admin/users',
            builder: (_, _) => const AdminStaffScreen(),
          ),
          GoRoute(
            path: '/admin/tariff',
            builder: (_, _) => const AdminTariffScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, _) => const ProfileScreen(),
          ),
        ],
      ),

      // Secondary routes linked from Dashboard
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/appointments/new',
        builder: (_, state) => BookAppointmentScreen(
          initialClinicId: state.uri.queryParameters['clinicId'],
          initialDentistId: state.uri.queryParameters['dentistId'],
        ),
      ),
      GoRoute(
        path: '/appointments/:id',
        builder: (_, _) => const _UpcomingModuleScreen(
          title: 'Randevu Detayı',
          icon: Icons.event_note_rounded,
          showBack: true,
        ),
      ),
      GoRoute(
        path: '/treatments/:id',
        builder: (_, state) => TreatmentPlansScreen(
          initialPlanId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/teeth/:patientId',
        builder: (_, state) => ToothChartScreen(
          patientId: state.pathParameters['patientId'] ?? '',
        ),
      ),
    ],
  );
});

class _RoleAwareHomeRoute extends ConsumerWidget {
  const _RoleAwareHomeRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.valueOrNull;
    if (userAsync.isLoading && user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (user != null && user.isSecretary) {
      return const SecretaryAppointmentsScreen();
    }
    if (user != null && user.isAdmin) {
      return const AdminReportsScreen();
    }
    return const DashboardScreen();
  }
}

class _RoleAwareAppointmentsRoute extends ConsumerWidget {
  const _RoleAwareAppointmentsRoute({
    this.initialClinicId,
    this.initialDentistId,
  });

  final String? initialClinicId;
  final String? initialDentistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.valueOrNull;
    if (userAsync.isLoading && user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (user != null && user.isDentist) {
      return const DentistAppointmentsScreen();
    }
    return BookAppointmentScreen(
      initialClinicId: initialClinicId,
      initialDentistId: initialDentistId,
    );
  }
}

class _RoleAwareTreatmentsRoute extends ConsumerWidget {
  const _RoleAwareTreatmentsRoute({this.initialPatientId});

  final String? initialPatientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.valueOrNull;
    if (userAsync.isLoading && user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (user != null && user.isDentist) {
      return DentistTreatmentsScreen(initialPatientId: initialPatientId);
    }
    return const TreatmentPlansScreen();
  }
}

class _UpcomingModuleScreen extends StatelessWidget {
  const _UpcomingModuleScreen({
    required this.title,
    required this.icon,
    this.showBack = false,
  });

  final String title;
  final IconData icon;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: showBack,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Bu ekran bir sonraki adımda tasarlanıp eklenecektir.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
