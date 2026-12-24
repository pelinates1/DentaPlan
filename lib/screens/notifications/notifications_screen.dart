import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/denta_app_bar.dart';

enum _NotificationFilter { all, unread }

/// S15 — Realtime Notifications Screen (Tarih Gruplu Akış — Bugün / Daha Önce)
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  _NotificationFilter _filter = _NotificationFilter.all;
  final Set<String> _locallyReadIds = <String>{};
  bool _markingAll = false;
  String? _alertMessage;
  bool _alertIsSuccess = false;

  bool _isRead(AppNotification n) => n.isRead || _locallyReadIds.contains(n.id);

  bool _isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatRelativeTime(DateTime utcTime) {
    final local = utcTime.toLocal();
    final now = DateTime.now();
    final diff = now.difference(local);

    if (diff.inSeconds < 60 && !diff.isNegative) {
      return 'Az önce';
    }
    if (diff.inMinutes < 60 && !diff.isNegative) {
      return '${diff.inMinutes} dk önce';
    }
    if (_isSameCalendarDay(local, now)) {
      return '${diff.inHours.clamp(1, 23)} saat önce';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (_isSameCalendarDay(local, yesterday)) {
      return 'Dün · ${DateFormat('HH:mm', 'tr_TR').format(local)}';
    }
    return DateFormat('d MMMM · HH:mm', 'tr_TR').format(local);
  }

  Future<void> _markOneRead(AppNotification item) async {
    if (_isRead(item)) return;
    setState(() => _locallyReadIds.add(item.id));
    try {
      await ref
          .read(communicationRepositoryProvider)
          .markNotificationRead(item.id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locallyReadIds.remove(item.id);
        _alertMessage = e.toString();
        _alertIsSuccess = false;
      });
    }
  }

  Future<void> _markAllRead(List<AppNotification> items) async {
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null || _markingAll) return;

    final unreadIds =
        items.where((n) => !_isRead(n)).map((n) => n.id).toList();
    if (unreadIds.isEmpty) return;

    setState(() {
      _markingAll = true;
      _locallyReadIds.addAll(unreadIds);
      _alertMessage = null;
    });

    try {
      await ref
          .read(communicationRepositoryProvider)
          .markAllNotificationsRead(user.id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locallyReadIds.removeAll(unreadIds);
        _alertMessage = e.toString();
        _alertIsSuccess = false;
      });
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _handleNotificationTap(AppNotification item) async {
    await _markOneRead(item);
    if (!mounted) return;
    final user = ref.read(currentUserProvider).valueOrNull;
    final entityId = item.relatedEntityId;
    switch (item.type) {
      case 'treatment_plan':
      case 'payment':
        if (entityId != null && entityId.isNotEmpty) {
          context.push('/treatments/$entityId');
        } else {
          context.go('/treatments');
        }
      case 'appointment':
      case 'session_note':
        if (user != null && !user.isPatient && entityId != null && entityId.isNotEmpty) {
          context.push('/appointments/$entityId');
        }
      default:
        break;
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final notificationsAsync = ref.watch(notificationsStreamProvider);
    final allItems = notificationsAsync.valueOrNull ?? const <AppNotification>[];

    final unreadCount = allItems.where((n) => !_isRead(n)).length;
    final shownItems = _filter == _NotificationFilter.unread
        ? allItems.where((n) => !_isRead(n)).toList()
        : allItems;

    final now = DateTime.now();
    final todayItems = shownItems
        .where((n) => _isSameCalendarDay(n.createdAt.toLocal(), now))
        .toList();
    final olderItems = shownItems
        .where((n) => !_isSameCalendarDay(n.createdAt.toLocal(), now))
        .toList();

    final isWide = MediaQuery.sizeOf(context).width >= 820;
    final hPad = isWide ? 28.0 : 16.0;

    return Scaffold(
      appBar: const DentaAppBar(automaticallyImplyLeading: false),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(notificationsStreamProvider);
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 18, hPad, 32),
          children: [
            // Sub-header: Icon-Only Back Arrow + Title + Badge (left) & Compact Mark-All Pill (right)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _BackIconButton(isDark: isDark, onTap: _handleBack),
                    const SizedBox(width: 12),
                    Text(
                      'Bildirimler',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (unreadCount > 0) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.skyAccent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppTheme.skyAccent.withValues(alpha: 0.38),
                          ),
                        ),
                        child: Text(
                          '$unreadCount yeni',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppTheme.skyLight
                                : const Color(0xFF0284C7),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Opacity(
                  opacity: unreadCount > 0 ? 1.0 : 0.45,
                  child: InkWell(
                    onTap: unreadCount == 0 || _markingAll
                        ? null
                        : () => _markAllRead(allItems),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.iceBlue
                            .withValues(alpha: isDark ? 0.12 : 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.skyAccent.withValues(alpha: 0.38),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_markingAll)
                            const SizedBox(
                              width: 13,
                              height: 13,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.skyAccent,
                              ),
                            )
                          else
                            Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: isDark
                                  ? AppTheme.skyLight
                                  : const Color(0xFF0284C7),
                            ),
                          const SizedBox(width: 6),
                          Text(
                            'Tümünü Okundu İşaretle',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppTheme.skyLight
                                  : const Color(0xFF0284C7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Filter Pills: Tümü | Okunmamış
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterPill(
                  label: 'Tümü (${allItems.length})',
                  active: _filter == _NotificationFilter.all,
                  isDark: isDark,
                  onTap: () =>
                      setState(() => _filter = _NotificationFilter.all),
                ),
                _FilterPill(
                  label: 'Okunmamış ($unreadCount)',
                  active: _filter == _NotificationFilter.unread,
                  isDark: isDark,
                  onTap: () =>
                      setState(() => _filter = _NotificationFilter.unread),
                ),
              ],
            ),

            if (_alertMessage != null) ...[
              const SizedBox(height: 14),
              AuthAlertBanner(
                message: _alertMessage!,
                isSuccess: _alertIsSuccess,
                onDismissed: () => setState(() => _alertMessage = null),
              ),
            ],

            const SizedBox(height: 18),

            if (notificationsAsync.isLoading && allItems.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.skyAccent),
                ),
              )
            else if (notificationsAsync.hasError && allItems.isEmpty)
              AuthAlertBanner(
                message:
                    'Bildirimler yüklenemedi: ${notificationsAsync.error}',
              )
            else if (shownItems.isEmpty)
              _EmptyNotificationsCard(
                isDark: isDark,
                unreadOnly: _filter == _NotificationFilter.unread,
              )
            else ...[
              if (todayItems.isNotEmpty) ...[
                _GroupHeading(label: 'BUGÜN', isDark: isDark),
                const SizedBox(height: 10),
                ...todayItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _NotificationFeedCard(
                      item: item,
                      isRead: _isRead(item),
                      timeLabel: _formatRelativeTime(item.createdAt),
                      isDark: isDark,
                      onTap: () => _handleNotificationTap(item),
                    ),
                  ),
                ),
              ],
              if (olderItems.isNotEmpty) ...[
                if (todayItems.isNotEmpty) const SizedBox(height: 8),
                _GroupHeading(label: 'DAHA ÖNCE', isDark: isDark),
                const SizedBox(height: 10),
                ...olderItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _NotificationFeedCard(
                      item: item,
                      isRead: _isRead(item),
                      timeLabel: _formatRelativeTime(item.createdAt),
                      isDark: isDark,
                      onTap: () => _handleNotificationTap(item),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _BackIconButton extends StatelessWidget {
  const _BackIconButton({required this.isDark, required this.onTap});

  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceSlate : Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isDark
                ? AppTheme.skyLight.withValues(alpha: 0.24)
                : const Color(0xFFCBD5E1),
          ),
        ),
        child: Icon(
          Icons.chevron_left_rounded,
          size: 24,
          color: isDark ? AppTheme.skyLight : AppTheme.midnightNavy,
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.active,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
                )
              : null,
          color: active
              ? null
              : (isDark ? const Color(0xFF101B32) : Colors.white),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: active
                ? Colors.transparent
                : (isDark
                    ? AppTheme.skyLight.withValues(alpha: 0.22)
                    : const Color(0xFFCBD5E1)),
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppTheme.iceBlue.withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: active
                ? Colors.white
                : (isDark ? AppTheme.mutedSlate : const Color(0xFF475569)),
          ),
        ),
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading({required this.label, required this.isDark});

  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
        ),
      ),
    );
  }
}

class _NotificationFeedCard extends StatelessWidget {
  const _NotificationFeedCard({
    required this.item,
    required this.isRead,
    required this.timeLabel,
    required this.isDark,
    required this.onTap,
  });

  final AppNotification item;
  final bool isRead;
  final String timeLabel;
  final bool isDark;
  final VoidCallback onTap;

  (IconData, Color) _styleForType(String type) {
    switch (type) {
      case 'appointment':
        return (Icons.event_available_rounded, AppTheme.skyAccent);
      case 'treatment_plan':
        return (Icons.medical_services_rounded, const Color(0xFF22C55E));
      case 'payment':
        return (Icons.payments_rounded, const Color(0xFFF59E0B));
      case 'session_note':
        return (Icons.note_alt_rounded, const Color(0xFF38BDF8));
      case 'review':
        return (Icons.star_rounded, const Color(0xFFFBBF24));
      default:
        return (Icons.notifications_rounded, AppTheme.skyLight);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, accent) = _styleForType(item.type);
    final iconColor = isRead ? AppTheme.mutedSlate : accent;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          gradient: !isRead
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [
                          AppTheme.cobaltBlue.withValues(alpha: 0.22),
                          AppTheme.iceBlue.withValues(alpha: 0.10),
                        ]
                      : [
                          const Color(0xFFE0F2FE),
                          const Color(0xFFF0F9FF),
                        ],
                )
              : null,
          color: isRead
              ? (isDark ? AppTheme.surfaceSlate : Colors.white)
              : null,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: !isRead
                ? AppTheme.skyAccent.withValues(alpha: isDark ? 0.52 : 0.65)
                : (isDark
                    ? AppTheme.skyLight.withValues(alpha: 0.18)
                    : const Color(0xFFE2E8F0)),
            width: !isRead ? 1.25 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left glowing accent strip for unread notifications
                if (!isRead)
                  Container(
                    width: 4,
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppTheme.skyAccent, AppTheme.cobaltBlue],
                      ),
                      borderRadius: BorderRadius.horizontal(
                        right: Radius.circular(4),
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      !isRead ? 12 : 16,
                      14,
                      16,
                      14,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Type Icon Tile
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: iconColor.withValues(
                              alpha: isRead ? 0.12 : 0.16,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: iconColor.withValues(
                                alpha: isRead ? 0.22 : 0.35,
                              ),
                            ),
                          ),
                          child: Icon(icon, size: 20, color: iconColor),
                        ),
                        const SizedBox(width: 13),
                        // Title + Timestamp + Body
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: isRead
                                            ? FontWeight.w600
                                            : FontWeight.w700,
                                        color: isRead
                                            ? (isDark
                                                ? const Color(0xFFCBD5E1)
                                                : const Color(0xFF334155))
                                            : (isDark
                                                ? Colors.white
                                                : AppTheme.midnightNavy),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    timeLabel,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.mutedSlate,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.body,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.42,
                                  color: isDark
                                      ? AppTheme.mutedSlate
                                      : const Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isRead) ...[
                          const SizedBox(width: 10),
                          Container(
                            width: 9,
                            height: 9,
                            margin: const EdgeInsets.only(top: 5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.skyAccent,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.skyAccent
                                      .withValues(alpha: 0.7),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ] else if (item.type == 'payment' ||
                            item.type == 'treatment_plan') ...[
                          const SizedBox(width: 6),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: AppTheme.mutedSlate.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyNotificationsCard extends StatelessWidget {
  const _EmptyNotificationsCard({
    required this.isDark,
    required this.unreadOnly,
  });

  final bool isDark;
  final bool unreadOnly;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceSlate : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? AppTheme.skyLight.withValues(alpha: 0.2)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.skyAccent.withValues(alpha: 0.14),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 28,
              color: AppTheme.skyAccent,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            unreadOnly
                ? 'Okunmamış bildiriminiz yok'
                : 'Henüz bildiriminiz yok',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : AppTheme.midnightNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Randevu onayları, tamamlanan tedaviler, ödeme hareketleri ve bakım notları burada görünecek.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppTheme.mutedSlate : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}
