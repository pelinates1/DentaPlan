import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/user_models.dart';
import '../../providers/app_providers.dart';
import '../../screens/appointments/book_appointment_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/auth/splash_screen.dart';
import '../../screens/dashboard/dashboard_screen.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/role_badge.dart';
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

    return null;
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final userAsync = ref.watch(currentUserProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      if (userAsync.isLoading) return null;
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
            builder: (_, _) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/explore',
            builder: (_, _) => const _UpcomingModuleScreen(
              title: 'Keşfet',
              icon: Icons.search_rounded,
            ),
          ),
          GoRoute(
            path: '/appointments',
            builder: (_, state) => BookAppointmentScreen(
              initialClinicId: state.uri.queryParameters['clinicId'],
              initialDentistId: state.uri.queryParameters['dentistId'],
            ),
          ),
          GoRoute(
            path: '/treatments',
            builder: (_, _) => const _UpcomingModuleScreen(
              title: 'Tedaviler',
              icon: Icons.medical_services_rounded,
            ),
          ),
          GoRoute(
            path: '/payments',
            builder: (_, _) => const _UpcomingModuleScreen(
              title: 'Ödemeler',
              icon: Icons.payments_rounded,
            ),
          ),
          GoRoute(
            path: '/clinic/analytics',
            builder: (_, _) => const _UpcomingModuleScreen(
              title: 'Raporlar',
              icon: Icons.bar_chart_rounded,
            ),
          ),
          GoRoute(
            path: '/admin/users',
            builder: (_, _) => const _UpcomingModuleScreen(
              title: 'Yönetim',
              icon: Icons.admin_panel_settings_rounded,
            ),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, _) => const _ProfileQuickView(),
          ),
        ],
      ),

      // Secondary routes linked from Dashboard
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const _UpcomingModuleScreen(
          title: 'Bildirimler',
          icon: Icons.notifications_outlined,
          showBack: true,
        ),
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
        builder: (_, _) => const _UpcomingModuleScreen(
          title: 'Tedavi Planı Detayı',
          icon: Icons.medical_services_outlined,
          showBack: true,
        ),
      ),
      GoRoute(
        path: '/teeth/:patientId',
        builder: (_, _) => const _UpcomingModuleScreen(
          title: 'Diş Şemam (Odontogram)',
          icon: Icons.grid_view_rounded,
          showBack: true,
        ),
      ),
    ],
  );
});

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

class _ProfileQuickView extends ConsumerWidget {
  const _ProfileQuickView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (user != null) ...[
                  Text(
                    user.fullName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: RoleBadge(
                      roleCode: user.roleCode,
                      roleName: user.roleName,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                FilledButton.icon(
                  onPressed: () async {
                    await ref.read(currentUserProvider.notifier).signOut();
                    if (context.mounted) context.go('/login');
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Çıkış Yap'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
