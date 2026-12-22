import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/user_models.dart';
import '../../providers/app_providers.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/auth/splash_screen.dart';
import '../../widgets/role_badge.dart';
import '../../widgets/tooth_logo.dart';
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
      GoRoute(
        path: '/home',
        builder: (_, _) => const _AuthenticatedLandingView(),
      ),
    ],
  );
});

class _AuthenticatedLandingView extends ConsumerWidget {
  const _AuthenticatedLandingView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('DentaPlan'),
        actions: [
          IconButton(
            tooltip: 'Çıkış Yap',
            onPressed: () async {
              await ref.read(currentUserProvider.notifier).signOut();
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ToothLogo(size: 72),
              const SizedBox(height: 16),
              Text(
                'Hoş geldin, ${user?.fullName ?? 'Kullanıcı'}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              if (user != null) ...[
                const SizedBox(height: 10),
                RoleBadge(
                  roleCode: user.roleCode,
                  roleName: user.roleName,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
