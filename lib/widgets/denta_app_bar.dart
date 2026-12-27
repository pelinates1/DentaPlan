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
    final user = ref.watch(currentUserProvider).valueOrNull;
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

        // Notifications Button (Patient only; hidden for Dentist, Secretary, Admin)
        if (user?.isDentist != true &&
            user?.isSecretary != true &&
            user?.isAdmin != true)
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

        // Quick Logout Button for staff roles without Profil tab
        if (user?.isDentist == true ||
            user?.isSecretary == true ||
            user?.isAdmin == true)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Tooltip(
              message: 'Çıkış Yap',
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    barrierColor: Colors.black.withValues(alpha: 0.7),
                    builder: (ctx) {
                      final dDark = Theme.of(ctx).brightness == Brightness.dark;
                      return Dialog(
                        backgroundColor: Colors.transparent,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 380),
                          child: Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: dDark
                                  ? AppTheme.midnightNavy
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: dDark
                                    ? AppTheme.skyLight.withValues(alpha: 0.28)
                                    : const Color(0xFFCBD5E1),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Çıkış Yap',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: dDark
                                        ? Colors.white
                                        : AppTheme.midnightNavy,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Oturumunuzu kapatmak istediğinize emin misiniz?',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: dDark
                                        ? const Color(0xFFCBD5E1)
                                        : const Color(0xFF475569),
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(false),
                                        child: const Text('Vazgeç'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(true),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFFEF4444),
                                          foregroundColor: Colors.white,
                                          minimumSize:
                                              const Size.fromHeight(46),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: const Text(
                                          'Çıkış Yap',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                  if (confirm == true) {
                    await ref.read(currentUserProvider.notifier).signOut();
                    if (context.mounted) context.go('/login');
                  }
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Icon(
                    Icons.logout_rounded,
                    size: 19,
                    color: Color(0xFFF87171),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
