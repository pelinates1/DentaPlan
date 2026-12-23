import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/rbac_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;
}

/// Bottom navigation bar with large rounded top corners (Geniş Yuvarlak Köşeli
/// Cam Bar), Ana Sayfa centered (index 2 of 5), glowing top light beam + soft
/// blue vertical spotlight on active/hovered tab.
class ResponsiveScaffold extends ConsumerWidget {
  const ResponsiveScaffold({
    super.key,
    required this.currentPath,
    required this.child,
  });

  final String currentPath;
  final Widget child;

  List<_NavItem> _destinationsForRole(String roleCode) {
    switch (roleCode) {
      case AppRoleCode.admin:
        return const [
          _NavItem(
            label: 'Yönetim',
            icon: Icons.admin_panel_settings_outlined,
            selectedIcon: Icons.admin_panel_settings_rounded,
            route: '/admin/users',
          ),
          _NavItem(
            label: 'Raporlar',
            icon: Icons.bar_chart_outlined,
            selectedIcon: Icons.bar_chart_rounded,
            route: '/clinic/analytics',
          ),
          _NavItem(
            label: 'Ana Sayfa',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            route: '/home',
          ),
          _NavItem(
            label: 'Randevular',
            icon: Icons.calendar_month_outlined,
            selectedIcon: Icons.calendar_month_rounded,
            route: '/appointments',
          ),
          _NavItem(
            label: 'Profil',
            icon: Icons.person_outline_rounded,
            selectedIcon: Icons.person_rounded,
            route: '/profile',
          ),
        ];
      case AppRoleCode.secretary:
        return const [
          _NavItem(
            label: 'Randevular',
            icon: Icons.calendar_month_outlined,
            selectedIcon: Icons.calendar_month_rounded,
            route: '/appointments',
          ),
          _NavItem(
            label: 'Ödemeler',
            icon: Icons.payments_outlined,
            selectedIcon: Icons.payments_rounded,
            route: '/payments',
          ),
          _NavItem(
            label: 'Ana Sayfa',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            route: '/home',
          ),
          _NavItem(
            label: 'Raporlar',
            icon: Icons.bar_chart_outlined,
            selectedIcon: Icons.bar_chart_rounded,
            route: '/clinic/analytics',
          ),
          _NavItem(
            label: 'Profil',
            icon: Icons.person_outline_rounded,
            selectedIcon: Icons.person_rounded,
            route: '/profile',
          ),
        ];
      case AppRoleCode.dentist:
        return const [
          _NavItem(
            label: 'Keşfet',
            icon: Icons.search_outlined,
            selectedIcon: Icons.search_rounded,
            route: '/explore',
          ),
          _NavItem(
            label: 'Randevular',
            icon: Icons.calendar_month_outlined,
            selectedIcon: Icons.calendar_month_rounded,
            route: '/appointments',
          ),
          _NavItem(
            label: 'Ana Sayfa',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            route: '/home',
          ),
          _NavItem(
            label: 'Tedaviler',
            icon: Icons.medical_services_outlined,
            selectedIcon: Icons.medical_services_rounded,
            route: '/treatments',
          ),
          _NavItem(
            label: 'Profil',
            icon: Icons.person_outline_rounded,
            selectedIcon: Icons.person_rounded,
            route: '/profile',
          ),
        ];
      case AppRoleCode.patient:
      default:
        return const [
          _NavItem(
            label: 'Keşfet',
            icon: Icons.search_outlined,
            selectedIcon: Icons.search_rounded,
            route: '/explore',
          ),
          _NavItem(
            label: 'Randevular',
            icon: Icons.calendar_month_outlined,
            selectedIcon: Icons.calendar_month_rounded,
            route: '/appointments',
          ),
          _NavItem(
            label: 'Ana Sayfa',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            route: '/home',
          ),
          _NavItem(
            label: 'Tedaviler',
            icon: Icons.medical_services_outlined,
            selectedIcon: Icons.medical_services_rounded,
            route: '/treatments',
          ),
          _NavItem(
            label: 'Profil',
            icon: Icons.person_outline_rounded,
            selectedIcon: Icons.person_rounded,
            route: '/profile',
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final roleCode = user?.roleCode ?? AppRoleCode.patient;
    final items = _destinationsForRole(roleCode);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    var selectedIndex = items.indexWhere((i) => currentPath.startsWith(i.route));
    if (selectedIndex < 0) selectedIndex = 2; // Center Ana Sayfa

    const topRadius = BorderRadius.vertical(top: Radius.circular(26));

    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF162848), Color(0xFF101C34)],
                )
              : null,
          color: isDark ? null : Colors.white,
          borderRadius: topRadius,
          border: Border.all(
            color: isDark
                ? AppTheme.skyLight.withValues(alpha: 0.42)
                : const Color(0xFFBAE6FD),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.iceBlue.withValues(alpha: isDark ? 0.18 : 0.10),
              blurRadius: 22,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: topRadius,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: List.generate(items.length, (idx) {
                  final item = items[idx];
                  return Expanded(
                    child: _BeamNavTab(
                      item: item,
                      selected: idx == selectedIndex,
                      isDark: isDark,
                      onTap: () => context.go(item.route),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BeamNavTab extends StatefulWidget {
  const _BeamNavTab({
    required this.item,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  State<_BeamNavTab> createState() => _BeamNavTabState();
}

class _BeamNavTabState extends State<_BeamNavTab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;
    final isDark = widget.isDark;

    final Gradient? spotGradient = sel
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.iceBlue.withValues(alpha: isDark ? 0.28 : 0.16),
              AppTheme.cobaltBlue.withValues(alpha: 0.02),
            ],
          )
        : _hovered
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppTheme.skyAccent.withValues(alpha: isDark ? 0.12 : 0.08),
                  Colors.transparent,
                ],
              )
            : null;

    final iconColor = sel
        ? (isDark ? AppTheme.skyLight : const Color(0xFF0284C7))
        : _hovered
            ? (isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155))
            : (isDark ? const Color(0xFF8DA4C4) : const Color(0xFF64748B));

    final labelColor = sel
        ? (isDark ? const Color(0xFFF8FAFC) : AppTheme.midnightNavy)
        : iconColor;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(gradient: spotGradient),
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Glowing top light beam
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 3,
                width: sel ? 46 : (_hovered ? 24 : 0),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppTheme.cobaltBlue,
                      AppTheme.skyAccent,
                      AppTheme.skyLight,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: sel
                      ? [
                          BoxShadow(
                            color: AppTheme.skyAccent.withValues(alpha: 0.9),
                            blurRadius: 10,
                            spreadRadius: 0.5,
                          ),
                        ]
                      : null,
                ),
              ),
              Icon(
                sel ? widget.item.selectedIcon : widget.item.icon,
                size: 21,
                color: iconColor,
              ),
              const SizedBox(height: 4),
              Text(
                widget.item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                  color: labelColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
