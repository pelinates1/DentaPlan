import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import 'tooth_logo.dart';

/// Shared top AppBar used across all main screens:
/// Left: ToothLogo + DentaPlan (or custom [titleText])
/// Right: Sun/Moon theme toggle button + Notifications button with unread dot
class DentaAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const DentaAppBar({
    super.key,
    this.titleText,
    this.automaticallyImplyLeading = true,
  });

  final String? titleText;
  final bool automaticallyImplyLeading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    final boxBg = isDark ? const Color(0xFF16294A) : const Color(0xFFE0F2FE);
    final boxBorder = AppTheme.skyAccent.withValues(alpha: 0.45);
    final iconColor = isDark ? AppTheme.skyLight : const Color(0xFF0284C7);

    return AppBar(
      automaticallyImplyLeading: automaticallyImplyLeading,
      backgroundColor: isDark ? const Color(0xFF111E36) : Colors.white,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: isDark
              ? AppTheme.skyAccent.withValues(alpha: 0.28)
              : const Color(0xFFE2E8F0),
        ),
      ),
      title: titleText != null
          ? Text(titleText!)
          : const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ToothLogo(size: 30),
                SizedBox(width: 10),
                Text('DentaPlan'),
              ],
            ),
      actions: [
        // Sun / Moon Theme Toggle
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: Tooltip(
            message: isDark ? 'Açık Tema' : 'Koyu Tema',
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                ref.read(themeModeProvider.notifier).state =
                    isDark ? ThemeMode.light : ThemeMode.dark;
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: boxBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: boxBorder),
                ),
                child: Icon(
                  isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  size: 20,
                  color: iconColor,
                ),
              ),
            ),
          ),
        ),

        // Notifications Button
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Tooltip(
            message: 'Bildirimler',
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => context.push('/notifications'),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: boxBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: boxBorder),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 21,
                      color: iconColor,
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: AppTheme.skyAccent,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color:
                                    AppTheme.skyAccent.withValues(alpha: 0.8),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
