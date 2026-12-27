import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/denta_app_bar.dart';
import '../../widgets/status_badge.dart';

enum _SecretaryApptFilter { pending, confirmed }

/// Secretary Page 1 — Randevu Onayı (Sadece O Günün Hastaları)
class SecretaryAppointmentsScreen extends ConsumerStatefulWidget {
  const SecretaryAppointmentsScreen({super.key});

  @override
  ConsumerState<SecretaryAppointmentsScreen> createState() =>
      _SecretaryAppointmentsScreenState();
}

class _SecretaryAppointmentsScreenState
    extends ConsumerState<SecretaryAppointmentsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  _SecretaryApptFilter _filter = _SecretaryApptFilter.pending;
  String? _busyApptId;
  String? _alertMessage;
  bool _alertIsSuccess = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _updateStatus(
    Appointment appt,
    AppointmentStatus newStatus,
  ) async {
    if (_busyApptId != null) return;
    if (newStatus == AppointmentStatus.confirmed && appt.isMissedWindow) {
      setState(() {
        _alertMessage = 'Randevu saati geçtiği için onay verilemez.';
        _alertIsSuccess = false;
      });
      return;
    }
    if (newStatus == AppointmentStatus.confirmed && DateTime.now().hour >= 17) {
      setState(() {
        _alertMessage = 'Saat 17:00 sonrası randevu onayı verilemez.';
        _alertIsSuccess = false;
      });
      return;
    }
    setState(() {
      _busyApptId = appt.id;
      _alertMessage = null;
    });
    try {
      await ref.read(appointmentRepositoryProvider).updateAppointmentStatus(
            appointmentId: appt.id,
            status: newStatus,
            notifyUserId: appt.patientId,
          );
      ref.invalidate(appointmentsProvider);
      if (!mounted) return;
      setState(() {
        _alertMessage = newStatus == AppointmentStatus.confirmed
            ? '${appt.patientName} randevusu onaylandı.'
            : '${appt.patientName} randevusu iptal edildi.';
        _alertIsSuccess = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _alertMessage = e.toString();
        _alertIsSuccess = false;
      });
    } finally {
      if (mounted) setState(() => _busyApptId = null);
    }
  }

  Future<void> _confirmCancel(Appointment appt) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.midnightNavy : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isDark
                    ? AppTheme.skyLight.withValues(alpha: 0.28)
                    : const Color(0xFFCBD5E1),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Randevuyu İptal Et',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppTheme.midnightNavy,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${appt.patientName} (${DateFormat('HH:mm', 'tr_TR').format(appt.scheduledAt.toLocal())}) randevusunu iptal etmek istediğinize emin misiniz?',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: isDark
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
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Vazgeç'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'İptal Et',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) {
      await _updateStatus(appt, AppointmentStatus.cancelled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final myClinicId = user?.clinicId;
    final appointmentsAsync = ref.watch(appointmentsProvider);
    final rawAppts = appointmentsAsync.valueOrNull ?? const <Appointment>[];
    final allAppts = (myClinicId != null && myClinicId.isNotEmpty)
        ? rawAppts.where((a) => a.clinicId == myClinicId).toList()
        : rawAppts;
    final today = DateTime.now();
    final isAfterApprovalCutoff = today.hour >= 17;

    final todayAppts = allAppts
        .where((a) =>
            _isSameDay(a.scheduledAt.toLocal(), today) &&
            a.status != AppointmentStatus.cancelled)
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final pendingList = todayAppts
        .where((a) => a.status == AppointmentStatus.requested)
        .toList();
    final confirmedList = todayAppts
        .where((a) => a.status == AppointmentStatus.confirmed)
        .toList();

    final query = _searchCtrl.text.trim().toLowerCase();
    final baseList =
        _filter == _SecretaryApptFilter.pending ? pendingList : confirmedList;
    final shownList = query.isEmpty
        ? baseList
        : baseList
            .where((a) =>
                a.patientName.toLowerCase().contains(query) ||
                a.dentistName.toLowerCase().contains(query) ||
                a.reason.toLowerCase().contains(query))
            .toList();

    final isWide = MediaQuery.sizeOf(context).width >= 820;
    final hPad = isWide ? 28.0 : 16.0;

    Widget selectableStatCard({
      required String label,
      required int count,
      required Color accentColor,
      required bool active,
      required VoidCallback onTap,
    }) {
      return InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: EdgeInsets.all(isWide ? 18 : 14),
          decoration: BoxDecoration(
            gradient: isDark
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: active
                        ? [const Color(0xFF1A3561), const Color(0xFF132544)]
                        : [const Color(0xFF162644), const Color(0xFF121E36)],
                  )
                : null,
            color: isDark
                ? null
                : (active ? const Color(0xFFE0F2FE) : Colors.white),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: active
                  ? AppTheme.skyAccent
                  : (isDark
                      ? AppTheme.skyLight.withValues(alpha: 0.22)
                      : const Color(0xFFCBD5E1)),
              width: active ? 1.6 : 1,
            ),
            boxShadow: active && isDark
                ? [
                    BoxShadow(
                      color: AppTheme.iceBlue.withValues(alpha: 0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: active
                      ? (isDark ? AppTheme.skyLight : const Color(0xFF0369A1))
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$count',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: const DentaAppBar(automaticallyImplyLeading: false),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(appointmentsProvider);
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 30),
          children: [
            Text(
              'Randevu Onayı',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),

            // 2 Clickable Top Summary Cards (Act Directly as Filter Tabs)
            Row(
              children: [
                Expanded(
                  child: selectableStatCard(
                    label: 'Onay Bekleyen',
                    count: pendingList.length,
                    accentColor: pendingList.isNotEmpty
                        ? const Color(0xFFEF4444)
                        : const Color(0xFF22C55E),
                    active: _filter == _SecretaryApptFilter.pending,
                    onTap: () =>
                        setState(() => _filter = _SecretaryApptFilter.pending),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: selectableStatCard(
                    label: 'Onaylanan',
                    count: confirmedList.length,
                    accentColor: const Color(0xFF22C55E),
                    active: _filter == _SecretaryApptFilter.confirmed,
                    onTap: () => setState(
                      () => _filter = _SecretaryApptFilter.confirmed,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Search Input Only (No Repeated Filter Pills)
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Hasta veya hekim ara...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Temizle',
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
              ),
            ),

            if (_alertMessage != null) ...[
              const SizedBox(height: 14),
              AuthAlertBanner(
                message: _alertMessage!,
                isSuccess: _alertIsSuccess,
                onDismissed: () => setState(() => _alertMessage = null),
              ),
            ],
            if (appointmentsAsync.hasError && allAppts.isEmpty) ...[
              const SizedBox(height: 14),
              AuthAlertBanner(
                message: 'Randevular yüklenemedi: ${appointmentsAsync.error}',
              ),
            ],
            const SizedBox(height: 16),

            if (appointmentsAsync.isLoading && allAppts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 56),
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.skyAccent),
                ),
              )
            else if (shownList.isEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.surfaceSlate : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? AppTheme.skyLight.withValues(alpha: 0.2)
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Center(
                  child: Text(
                    _filter == _SecretaryApptFilter.pending
                        ? 'Onay bekleyen randevu bulunmuyor.'
                        : 'Onaylanan randevu bulunmuyor.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              ...shownList.map((appt) {
                final local = appt.scheduledAt.toLocal();
                final isBusy = _busyApptId == appt.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.surfaceSlate : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isDark
                          ? AppTheme.skyLight.withValues(alpha: 0.22)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 82,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
                          ),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              DateFormat('HH:mm', 'tr_TR').format(local),
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat('d MMM', 'tr_TR').format(local),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFE0F2FE),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    appt.patientName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusBadge(
                                  label: appt.isMissedWindow
                                      ? 'Randevu saati geçti'
                                      : appt.status.label,
                                  color: appt.isMissedWindow
                                      ? const Color(0xFF64748B)
                                      : appt.status.color,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              appt.reason.trim().isNotEmpty
                                  ? '${appt.dentistName} · ${appt.reason}'
                                  : appt.dentistName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDark
                                    ? const Color(0xFFBAE6FD)
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (appt.status == AppointmentStatus.requested) ...[
                        const SizedBox(width: 10),
                        if (isBusy)
                          const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.skyAccent,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 7,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (appt.isMissedWindow || isAfterApprovalCutoff)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF1E293B)
                                        : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isDark
                                          ? const Color(0xFF475569)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.lock_clock_rounded,
                                        size: 14,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        appt.isMissedWindow
                                            ? 'Randevu saati geçti'
                                            : '17:00 sonrası onay verilemez',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? const Color(0xFF94A3B8)
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => _updateStatus(
                                    appt,
                                    AppointmentStatus.confirmed,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF22C55E)
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFF22C55E)
                                            .withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: const Text(
                                      '✓ Onayla',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF4ADE80),
                                      ),
                                    ),
                                  ),
                                ),
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _confirmCancel(appt),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEF4444)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFFEF4444)
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: const Text(
                                    '✕ İptal',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFF87171),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
