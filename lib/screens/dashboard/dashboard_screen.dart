import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/denta_app_bar.dart';
import '../../widgets/role_badge.dart';
import '../../widgets/status_badge.dart';

/// S04 — Role-Aware Home Dashboard (Halkalı & Biletli Web + Mobile)
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final appointmentsAsync = ref.watch(appointmentsProvider);
    final plansAsync = ref.watch(treatmentPlansProvider);
    final paymentsAsync = ref.watch(paymentPlansProvider);

    final appointments = appointmentsAsync.valueOrNull ?? const <Appointment>[];
    final plans = plansAsync.valueOrNull ?? const <TreatmentPlan>[];
    final payments = paymentsAsync.valueOrNull ?? const <PaymentPlan>[];

    final upcomingAppointments = appointments
        .where((a) =>
            a.status == AppointmentStatus.confirmed ||
            a.status == AppointmentStatus.requested)
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final activePlans = plans
        .where((p) =>
            p.status == TreatmentPlanStatus.proposed ||
            p.status == TreatmentPlanStatus.approved ||
            p.status == TreatmentPlanStatus.inProgress)
        .toList();

    final planById = {for (final tp in plans) tp.id: tp};
    final startedPayments = payments.where((pp) {
      final tp = planById[pp.treatmentPlanId];
      if (tp == null) return true;
      return tp.completedItemsCount > 0 ||
          tp.items.any((i) => i.status == TreatmentItemStatus.completed);
    }).toList();

    final totalRemaining = startedPayments.fold<double>(
      0,
      (sum, p) => sum + p.remainingAmount,
    );
    final totalPaid = startedPayments.fold<double>(
      0,
      (sum, p) => sum + p.paidAmount,
    );

    return Scaffold(
      appBar: const DentaAppBar(automaticallyImplyLeading: false),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(appointmentsProvider);
          ref.invalidate(treatmentPlansProvider);
          ref.invalidate(paymentPlansProvider);
          if (user != null && user.isPatient) {
            ref.invalidate(toothChartProvider(user.id));
          }
        },
        child: user == null || user.isPatient
            ? _PatientHomeBody(
                user: user,
                appointments: appointments,
                upcomingAppointments: upcomingAppointments,
                activePlans: activePlans,
                payments: payments,
                totalRemaining: totalRemaining,
                totalPaid: totalPaid,
                loadError: appointmentsAsync.error?.toString() ??
                    plansAsync.error?.toString() ??
                    paymentsAsync.error?.toString(),
              )
            : user.isDentist
                ? _DentistHomeBody(
                    user: user,
                    appointments: appointments,
                    loadError: appointmentsAsync.error?.toString(),
                  )
                : _StaffDashboardBody(
                    user: user,
                    unreadCount: unreadCount,
                    upcomingAppointments: upcomingAppointments,
                    activePlans: activePlans,
                    totalRemaining: totalRemaining,
                  ),
      ),
    );
  }
}

String _formatDisplayName(String? raw) {
  final cleaned = (raw ?? '').trim();
  if (cleaned.isEmpty) return 'Kullanıcı';
  return cleaned
      .split(RegExp(r'\s+'))
      .map((w) => w.isEmpty
          ? ''
          : '${w[0].toUpperCase()}${w.length > 1 ? w.substring(1) : ''}')
      .join(' ');
}

/// Patient Home — Halkalı & Biletli Tasarım (Full-Width Web + Mobile)
class _PatientHomeBody extends ConsumerStatefulWidget {
  const _PatientHomeBody({
    required this.user,
    required this.appointments,
    required this.upcomingAppointments,
    required this.activePlans,
    required this.payments,
    required this.totalRemaining,
    required this.totalPaid,
    this.loadError,
  });

  final UserProfile? user;
  final List<Appointment> appointments;
  final List<Appointment> upcomingAppointments;
  final List<TreatmentPlan> activePlans;
  final List<PaymentPlan> payments;
  final double totalRemaining;
  final double totalPaid;
  final String? loadError;

  @override
  ConsumerState<_PatientHomeBody> createState() => _PatientHomeBodyState();
}

class _PatientHomeBodyState extends ConsumerState<_PatientHomeBody> {
  final PageController _pageCtrl = PageController();
  int _currentSlide = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  bool _isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _goToSlide(int index, int count) {
    final target = index.clamp(0, count - 1);
    _pageCtrl.animateToPage(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();

    // Today's active appointments within the 1-hour attendance window
    final todayAppointments = widget.upcomingAppointments.where((a) {
      final local = a.scheduledAt.toLocal();
      return _isSameCalendarDay(local, now) && !a.isMissedWindow;
    }).toList();

    final futureNext = widget.upcomingAppointments.firstWhere(
      (a) => a.scheduledAt.toLocal().isAfter(now),
      orElse: () => Appointment(
        id: '',
        patientId: '',
        dentistId: '',
        clinicId: '',
        scheduledAt: now,
      ),
    );
    final hasFutureNext = futureNext.id.isNotEmpty;

    if (_currentSlide >= todayAppointments.length &&
        todayAppointments.isNotEmpty) {
      _currentSlide = todayAppointments.length - 1;
    }

    final activePlan =
        widget.activePlans.isNotEmpty ? widget.activePlans.first : null;

    // Tooth chart summary
    final toothMap = widget.user != null
        ? (ref.watch(toothChartProvider(widget.user!.id)).valueOrNull ??
            const <int, ToothRecord>{})
        : const <int, ToothRecord>{};
    final nonHealthyRecords =
        toothMap.values.where((r) => r.status != ToothStatus.healthy).toList();
    final healthyCount = (32 - nonHealthyRecords.length).clamp(0, 32);
    final plannedCount =
        nonHealthyRecords.where((r) => r.status == ToothStatus.planned).length;

    // Latest completed appointment post-care instruction with smart expiry:
    // 1) If there is an upcoming appointment after the completed session, keep
    //    showing the note until that next appointment completes ("Sonraki randevuya kadar").
    // 2) Otherwise (timed note), show until its duration expires (parsed gün/hafta
    //    or default 7 days from session date), then hide automatically from Home.
    final completedAppts = widget.appointments
        .where((a) => a.status == AppointmentStatus.completed)
        .toList()
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    String? latestCareNote;
    String? careNoteBadge;
    if (completedAppts.isNotEmpty) {
      final lastCompleted = completedAppts.first;
      final notes = ref
              .watch(sessionNotesProvider(lastCompleted.id))
              .valueOrNull ??
          const <SessionNote>[];
      SessionNote? matchedNote;
      for (final n in notes) {
        if (n.postCareInstructions.trim().isNotEmpty) {
          matchedNote = n;
          break;
        }
      }
      if (matchedNote != null) {
        final hasNextAppt = widget.upcomingAppointments.any((a) {
          final endEst = a.scheduledAt
              .toLocal()
              .add(Duration(minutes: a.durationMinutes));
          return a.scheduledAt.isAfter(lastCompleted.scheduledAt) &&
              endEst.isAfter(now);
        });

        if (hasNextAppt) {
          latestCareNote = matchedNote.postCareInstructions.trim();
          careNoteBadge = 'Sonraki randevuya kadar';
        } else {
          // Timed validity: parse "X gün" / "X hafta" if mentioned, else default 7 days
          final lower = matchedNote.postCareInstructions.toLowerCase();
          Duration validFor = const Duration(days: 7);
          final weekMatch = RegExp(r'(\d+)\s*hafta').firstMatch(lower);
          final dayMatch = RegExp(r'(\d+)\s*g[uü]n').firstMatch(lower);
          final hourMatch = RegExp(r'(\d+)\s*saat').firstMatch(lower);
          if (weekMatch != null) {
            validFor = Duration(days: (int.tryParse(weekMatch.group(1)!) ?? 1) * 7);
          } else if (dayMatch != null) {
            validFor = Duration(days: int.tryParse(dayMatch.group(1)!) ?? 7);
          } else if (hourMatch != null) {
            validFor = Duration(hours: int.tryParse(hourMatch.group(1)!) ?? 24);
          }

          final baseTime = (matchedNote.createdAt ?? lastCompleted.scheduledAt).toLocal();
          final expiresAt = baseTime.add(validFor);
          if (expiresAt.isAfter(now)) {
            latestCareNote = matchedNote.postCareInstructions.trim();
            final remaining = expiresAt.difference(now);
            careNoteBadge = remaining.inDays >= 1
                ? '${remaining.inDays} gün kaldı'
                : '${remaining.inHours.clamp(1, 23)} saat kaldı';
          }
        }
      }
    }

    // Aggregate total across all payment plans whose treatments have started
    final allPlans =
        ref.watch(treatmentPlansProvider).valueOrNull ?? widget.activePlans;
    final startedPlanIds = allPlans
        .where((p) =>
            p.completedItemsCount > 0 ||
            p.items.any((i) => i.status == TreatmentItemStatus.completed))
        .map((p) => p.id)
        .toSet();
    final billablePayments = allPlans.isEmpty
        ? widget.payments
        : widget.payments
            .where((p) =>
                p.treatmentPlanId.isEmpty ||
                startedPlanIds.contains(p.treatmentPlanId))
            .toList();
    final totalRemainingPayment = billablePayments.fold<double>(
      0,
      (sum, p) => sum + p.remainingAmount,
    );

    final cardGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF162644), Color(0xFF121E36)],
          )
        : null;
    final cardBorder = isDark
        ? AppTheme.skyLight.withValues(alpha: 0.24)
        : const Color(0xFFBAE6FD);

    Widget buildTreatmentRingCard() {
      final progress = activePlan?.progress ?? 0.0;
      final pct = (progress * 100).round();

      return InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          if (activePlan != null) {
            context.push('/treatments/${activePlan.id}');
          } else {
            context.go('/treatments');
          }
        },
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: cardGradient,
            color: isDark ? null : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cardBorder),
          ),
          child: Row(
            children: [
              _ProgressRing(
                progress: progress,
                label: '%$pct',
                isDark: isDark,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Aktif Tedavi',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      activePlan != null
                          ? '${activePlan.completedItemsCount} / ${activePlan.totalItemsCount} işlem tamam'
                          : 'Aktif plan bulunmuyor',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      activePlan != null
                          ? '${activePlan.title} ›'
                          : 'Tedavileri Gör ›',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppTheme.skyLight
                            : const Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget buildPaymentCard() {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: cardGradient,
          color: isDark ? null : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Kalan Toplam Ödeme',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppFormatters.currency(totalRemainingPayment),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: isDark ? AppTheme.skyLight : AppTheme.midnightNavy,
              ),
            ),
          ],
        ),
      );
    }

    Widget buildToothCard() {
      return InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: widget.user != null
            ? () => context.push('/teeth/${widget.user!.id}')
            : null,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: cardGradient,
            color: isDark ? null : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Diş Şemam',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'İncele ›',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppTheme.skyLight
                          : const Color(0xFF0284C7),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              RichText(
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppTheme.midnightNavy,
                  ),
                  children: [
                    TextSpan(text: '$healthyCount '),
                    TextSpan(
                      text: '/ 32 sağlıklı',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                nonHealthyRecords.isEmpty
                    ? 'Tüm dişleriniz sağlıklı'
                    : '$plannedCount planlı • ${nonHealthyRecords.length - plannedCount} kayıtlı işlem',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 820;
        final hPad = isWide ? 28.0 : 16.0;

        return ListView(
          padding: EdgeInsets.fromLTRB(hPad, 22, hPad, 28),
          children: [
            // Side-by-Side Greeting (No right-side date pill)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  'Hoş geldiniz,',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                Text(
                  _formatDisplayName(widget.user?.fullName),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            if (widget.loadError != null) ...[
              AuthAlertBanner(message: 'Veri yüklenemedi: ${widget.loadError}'),
              const SizedBox(height: 14),
            ],

            // 1. Boarding-Pass Today's Appointment Ticket Card
            if (todayAppointments.isEmpty)
              Container(
                decoration: BoxDecoration(
                  gradient: isDark
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF163664), Color(0xFF112343)],
                        )
                      : const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFE0F2FE), Color(0xFFF0F9FF)],
                        ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.skyAccent.withValues(alpha: 0.48),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 96,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppTheme.cobaltBlue,
                                AppTheme.iceBlue,
                              ],
                            ),
                          ),
                          child: const Icon(
                            Icons.event_available_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 18,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Bugün için planlanmış randevunuz yok',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  hasFutureNext
                                      ? 'En yakın randevunuz: ${DateFormat('d MMMM • HH:mm', 'tr_TR').format(futureNext.scheduledAt.toLocal())}'
                                      : 'Randevu Al sekmesinden kolayca yeni randevu oluşturabilirsiniz.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isDark
                                        ? const Color(0xFFBAE6FD)
                                        : const Color(0xFF0369A1),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 108,
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: todayAppointments.length,
                  onPageChanged: (i) => setState(() => _currentSlide = i),
                  itemBuilder: (context, index) {
                    final appt = todayAppointments[index];
                    final localTime = appt.scheduledAt.toLocal();
                    final canGoPrev =
                        todayAppointments.length > 1 && index > 0;
                    final canGoNext = todayAppointments.length > 1 &&
                        index < todayAppointments.length - 1;

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        gradient: isDark
                            ? const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF163664), Color(0xFF112343)],
                              )
                            : const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFE0F2FE), Color(0xFFF0F9FF)],
                              ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.skyAccent.withValues(alpha: 0.48),
                          width: 1.2,
                        ),
                        boxShadow: isDark
                            ? [
                                BoxShadow(
                                  color:
                                      AppTheme.iceBlue.withValues(alpha: 0.16),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ]
                            : null,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(19),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Left Cobalt -> Ice Blue Block (Time + Date, NO "BUGÜN")
                            Container(
                              width: 120,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppTheme.cobaltBlue,
                                    AppTheme.iceBlue,
                                  ],
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    DateFormat('HH:mm', 'tr_TR')
                                        .format(localTime),
                                    style:
                                        theme.textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      height: 1.05,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    DateFormat('d MMMM', 'tr_TR')
                                        .format(localTime),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFE0F2FE),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Right Info + Bare Navigation Arrows (No Border Boxes)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 14,
                                ),
                                child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    appt.dentistName,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: theme
                                                        .textTheme.titleMedium
                                                        ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                StatusBadge(
                                                  label: appt.status.label,
                                                  color: appt.status.color,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              appt.clinicName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                color: isDark
                                                    ? const Color(0xFFBAE6FD)
                                                    : const Color(0xFF334155),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (canGoPrev || canGoNext)
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (canGoPrev)
                                              _BareSlideArrow(
                                                icon:
                                                    Icons.chevron_left_rounded,
                                                tooltip: 'Önceki randevu',
                                                onTap: () => _goToSlide(
                                                  index - 1,
                                                  todayAppointments.length,
                                                ),
                                              ),
                                            if (canGoNext)
                                              _BareSlideArrow(
                                                icon:
                                                    Icons.chevron_right_rounded,
                                                tooltip: 'Sonraki randevu',
                                                onTap: () => _goToSlide(
                                                  index + 1,
                                                  todayAppointments.length,
                                                ),
                                              ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Dot Indicators Below Card
              if (todayAppointments.length > 1) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(todayAppointments.length, (i) {
                    final active = i == _currentSlide;
                    return GestureDetector(
                      onTap: () => _goToSlide(i, todayAppointments.length),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 3.5),
                        height: 6,
                        width: active ? 20 : 6,
                        decoration: BoxDecoration(
                          color: active
                              ? AppTheme.skyAccent
                              : AppTheme.borderNavy,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ],
            const SizedBox(height: 18),

            // 2. 3 Equal Visual Cards (Circular Ring + Payment + Dental Chart)
            if (isWide)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: buildTreatmentRingCard()),
                    const SizedBox(width: 16),
                    Expanded(child: buildPaymentCard()),
                    const SizedBox(width: 16),
                    Expanded(child: buildToothCard()),
                  ],
                ),
              )
            else ...[
              buildTreatmentRingCard(),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: buildPaymentCard()),
                    const SizedBox(width: 12),
                    Expanded(child: buildToothCard()),
                  ],
                ),
              ),
            ],

            // Subtle Last Session Care Note Strip (only if dentist left a care note)
            if (latestCareNote != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.iceBlue.withValues(alpha: isDark ? 0.12 : 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.skyAccent.withValues(alpha: 0.30),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: AppTheme.skyAccent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Son seans bakım notu: $latestCareNote',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? const Color(0xFFE0F2FE)
                              : const Color(0xFF0C4A6E),
                        ),
                      ),
                    ),
                    if (careNoteBadge != null) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.iceBlue.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppTheme.skyAccent.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          careNoteBadge,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppTheme.skyLight
                                : const Color(0xFF0369A1),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _BareSlideArrow extends StatelessWidget {
  const _BareSlideArrow({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 28,
            color: isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
          ),
        ),
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({
    required this.progress,
    required this.label,
    required this.isDark,
  });

  final double progress;
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(56, 56),
            painter: _RingPainter(
              progress: progress.clamp(0.0, 1.0),
              trackColor:
                  isDark ? AppTheme.midnightNavy : const Color(0xFFE2E8F0),
              arcColor: AppTheme.skyAccent,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppTheme.midnightNavy,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.arcColor,
  });

  final double progress;
  final Color trackColor;
  final Color arcColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    final arcPaint = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.arcColor != arcColor;
}

/// Dentist Home — Bugünkü özet sayaçları + saatine göre alt alta randevular
class _DentistHomeBody extends ConsumerStatefulWidget {
  const _DentistHomeBody({
    required this.user,
    required this.appointments,
    this.loadError,
  });

  final UserProfile user;
  final List<Appointment> appointments;
  final String? loadError;

  @override
  ConsumerState<_DentistHomeBody> createState() => _DentistHomeBodyState();
}

class _DentistHomeBodyState extends ConsumerState<_DentistHomeBody> {
  String? _alertMessage;
  bool _alertIsSuccess = false;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _openCompleteSessionDialog(Appointment appt) async {
    final careCtrl = TextEditingController();
    final clinicalCtrl = TextEditingController();
    bool saving = false;

    List<TreatmentPlan> allPlans =
        ref.read(treatmentPlansProvider).valueOrNull ?? const <TreatmentPlan>[];
    if (allPlans.isEmpty) {
      try {
        allPlans = await ref.read(treatmentPlansProvider.future);
      } catch (_) {}
    }
    if (!mounted) return;

    final pendingItems = allPlans
        .where((p) =>
            p.patientId == appt.patientId &&
            p.status != TreatmentPlanStatus.cancelled &&
            p.status != TreatmentPlanStatus.completed)
        .expand((p) => p.items)
        .where((i) => i.status != TreatmentItemStatus.completed)
        .toList();

    final selectedItemIds = <String>{};
    if (pendingItems.isNotEmpty) {
      final matchingPlanItem = appt.treatmentPlanId != null
          ? pendingItems.where((i) => i.planId == appt.treatmentPlanId).toList()
          : const <TreatmentItem>[];
      selectedItemIds.add(
        matchingPlanItem.isNotEmpty
            ? matchingPlanItem.first.id
            : pendingItems.first.id,
      );
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              backgroundColor: isDark ? AppTheme.surfaceSlate : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: AppTheme.skyAccent.withValues(alpha: 0.4),
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${appt.patientName} — Seansı Tamamla',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (pendingItems.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Bu seansta tamamlanan tedavi adımları',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppTheme.skyLight
                                : const Color(0xFF0284C7),
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...pendingItems.map((item) {
                          final checked = selectedItemIds.contains(item.id);
                          return CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: checked,
                            onChanged: (v) {
                              setDialogState(() {
                                if (v == true) {
                                  selectedItemIds.add(item.id);
                                } else {
                                  selectedItemIds.remove(item.id);
                                }
                              });
                            },
                            title: Text(
                              item.procedureName,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: item.toothNumber != null
                                ? Text(
                                    'Diş #${item.toothNumber}',
                                    style: const TextStyle(fontSize: 12),
                                  )
                                : null,
                          );
                        }),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: clinicalCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Klinik Seans Notu (opsiyonel)',
                          hintText: 'Örn: Kanal şekillendirme yapıldı.',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: careCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'İşlem Sonrası Bakım Notu (opsiyonel)',
                          hintText:
                              'Örn: İlk 2 saat sıcak içecek tüketmeyin...',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: saving
                                ? null
                                : () => Navigator.of(ctx).pop(),
                            child: const Text('Vazgeç'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: saving
                                ? null
                                : () async {
                                    setDialogState(() => saving = true);
                                    try {
                                      await ref
                                          .read(appointmentRepositoryProvider)
                                          .completeAppointmentWithCareNote(
                                            appointmentId: appt.id,
                                            patientId: appt.patientId,
                                            clinicalSummary: clinicalCtrl.text,
                                            postCareInstructions: careCtrl.text,
                                          );
                                      for (final itemId in selectedItemIds) {
                                        await ref
                                            .read(treatmentRepositoryProvider)
                                            .completeTreatmentItem(
                                              itemId: itemId,
                                            );
                                      }
                                      ref.invalidate(appointmentsProvider);
                                      ref.invalidate(treatmentPlansProvider);
                                      ref.invalidate(
                                        toothChartProvider(appt.patientId),
                                      );
                                      ref.invalidate(
                                        sessionNotesProvider(appt.id),
                                      );
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      if (mounted) {
                                        setState(() {
                                          _alertMessage = selectedItemIds
                                                  .isNotEmpty
                                              ? '${appt.patientName} seansı ve seçilen tedavi adımları tamamlandı.'
                                              : '${appt.patientName} seansı tamamlandı.';
                                          _alertIsSuccess = true;
                                        });
                                      }
                                    } catch (e) {
                                      setDialogState(() => saving = false);
                                      if (mounted) {
                                        setState(() {
                                          _alertMessage = e.toString();
                                          _alertIsSuccess = false;
                                        });
                                      }
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(120, 42),
                            ),
                            child: saving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.deepInk,
                                    ),
                                  )
                                : const Text('Tamamla'),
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
      },
    );

    Future<void>.delayed(const Duration(milliseconds: 300), () {
      careCtrl.dispose();
      clinicalCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();

    final todayAppts = widget.appointments
        .where((a) =>
            a.dentistId == widget.user.id &&
            _isSameDay(a.scheduledAt.toLocal(), now) &&
            a.status != AppointmentStatus.cancelled)
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final confirmedCount = todayAppts
        .where((a) =>
            a.status == AppointmentStatus.confirmed && !a.isMissedWindow)
        .length;
    final pendingCount = todayAppts
        .where((a) =>
            a.status == AppointmentStatus.requested && !a.isMissedWindow)
        .length;

    final cardGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF162644), Color(0xFF121E36)],
          )
        : null;
    final cardBorder = isDark
        ? AppTheme.skyLight.withValues(alpha: 0.24)
        : const Color(0xFFBAE6FD);

    final isWide = MediaQuery.sizeOf(context).width >= 820;
    final hPad = isWide ? 28.0 : 16.0;

    Widget statCard(String label, int value, Color valColor) {
      return Container(
        padding: EdgeInsets.all(isWide ? 18 : 13),
        decoration: BoxDecoration(
          gradient: cardGradient,
          color: isDark ? null : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$value',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: valColor,
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(hPad, 22, hPad, 30),
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(
              'Hoş geldiniz,',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
            Text(
              _formatDisplayName(widget.user.fullName),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (widget.loadError != null) ...[
          AuthAlertBanner(message: 'Veri yüklenemedi: ${widget.loadError}'),
          const SizedBox(height: 14),
        ],
        if (_alertMessage != null) ...[
          AuthAlertBanner(
            message: _alertMessage!,
            isSuccess: _alertIsSuccess,
            onDismissed: () => setState(() => _alertMessage = null),
          ),
          const SizedBox(height: 14),
        ],

        // 3 Equal Summary Counters
        Row(
          children: [
            Expanded(
              child: statCard(
                'Bugünkü Randevu',
                todayAppts.length,
                isDark ? AppTheme.skyLight : AppTheme.midnightNavy,
              ),
            ),
            SizedBox(width: isWide ? 14 : 10),
            Expanded(
              child: statCard(
                'Onaylanan',
                confirmedCount,
                const Color(0xFF22C55E),
              ),
            ),
            SizedBox(width: isWide ? 14 : 10),
            Expanded(
              child: statCard(
                'Onay Bekleyen',
                pendingCount,
                pendingCount > 0
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF22C55E),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        Text(
          'Bugünkü Randevular',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),

        if (todayAppts.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.surfaceSlate : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cardBorder),
            ),
            child: Center(
              child: Text(
                'Bugün için planlanmış randevunuz bulunmuyor.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          ...todayAppts.map((appt) {
            final local = appt.scheduledAt.toLocal();
            final isDone = appt.status == AppointmentStatus.completed;
            final isMissed = appt.isMissedWindow;
            final isMutedTile = isDone || isMissed;
            final badgeLabel =
                isMissed ? 'Randevuya Gelmedi' : appt.status.label;
            final badgeColor =
                isMissed ? const Color(0xFF64748B) : appt.status.color;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () =>
                    context.go('/treatments?patientId=${appt.patientId}'),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.surfaceSlate : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: cardBorder),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            width: 96,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              gradient: isMutedTile
                                  ? null
                                  : const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        AppTheme.cobaltBlue,
                                        AppTheme.iceBlue,
                                      ],
                                    ),
                              color: isMutedTile
                                  ? AppTheme.mutedSlate.withValues(alpha: 0.18)
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  DateFormat('HH:mm', 'tr_TR').format(local),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: isMutedTile
                                        ? (isDark
                                            ? const Color(0xFFCBD5E1)
                                            : AppTheme.midnightNavy)
                                        : Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  DateFormat('d MMM', 'tr_TR').format(local),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: isMutedTile
                                        ? AppTheme.mutedSlate
                                        : const Color(0xFFE0F2FE),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 12,
                                runSpacing: 10,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          Text(
                                            appt.patientName,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          StatusBadge(
                                            label: badgeLabel,
                                            color: badgeColor,
                                          ),
                                        ],
                                      ),
                                      if (appt.reason.trim().isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          appt.reason,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (appt.status ==
                                          AppointmentStatus.confirmed &&
                                      !isMissed)
                                    InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () =>
                                          _openCompleteSessionDialog(appt),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.iceBlue
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: AppTheme.skyAccent
                                                .withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Text(
                                          '✓ Tamamla & Bakım Notu',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: isDark
                                                ? AppTheme.skyLight
                                                : const Color(0xFF0284C7),
                                          ),
                                        ),
                                      ),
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
            );
          }),
      ],
    );
  }
}

/// Staff Dashboard Body (Secretary / Admin)
class _StaffDashboardBody extends StatelessWidget {
  const _StaffDashboardBody({
    required this.user,
    required this.unreadCount,
    required this.upcomingAppointments,
    required this.activePlans,
    required this.totalRemaining,
  });

  final UserProfile user;
  final int unreadCount;
  final List<Appointment> upcomingAppointments;
  final List<TreatmentPlan> activePlans;
  final double totalRemaining;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Hoş geldiniz, ${_formatDisplayName(user.fullName)}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    RoleBadge(
                      roleCode: user.roleCode,
                      roleName: user.roleName,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _subtitleForRole(user),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 700 ? 4 : 2;
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.65,
              children: [
                _KpiCard(
                  title: 'Aktif Randevu',
                  value: '${upcomingAppointments.length}',
                  icon: Icons.calendar_today,
                  color: AppTheme.skyAccent,
                  onTap: () => context.go('/appointments'),
                ),
                _KpiCard(
                  title: 'Aktif Tedavi Planı',
                  value: '${activePlans.length}',
                  icon: Icons.medical_services,
                  color: AppTheme.iceBlue,
                  onTap: () => context.go('/treatments'),
                ),
                _KpiCard(
                  title: 'Kalan Bakiye',
                  value: AppFormatters.currency(totalRemaining),
                  icon: Icons.payments_outlined,
                  color: AppTheme.tertiaryAmber,
                  onTap: () => context.push('/payments'),
                ),
                _KpiCard(
                  title: 'Okunmamış Bildirim',
                  value: '$unreadCount',
                  icon: Icons.notifications_active_outlined,
                  color: AppTheme.skyLight,
                  onTap: () => context.push('/notifications'),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        Text(
          'Hızlı İşlemler',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ActionChip(
              avatar: const Icon(Icons.add_circle_outline, size: 18),
              label: const Text('Randevu Al'),
              onPressed: () => context.push('/appointments/new'),
            ),
            if (user.isDentist || user.isAdmin)
              ActionChip(
                avatar: const Icon(Icons.note_add_outlined, size: 18),
                label: const Text('Yeni Tedavi Planı'),
                onPressed: () => context.push('/treatments/new'),
              ),
            if (user.isSecretary || user.isAdmin)
              ActionChip(
                avatar: const Icon(Icons.payments_outlined, size: 18),
                label: const Text('Ödemeler'),
                onPressed: () => context.push('/payments'),
              ),
            if (user.isSecretary || user.isAdmin)
              ActionChip(
                avatar: const Icon(Icons.bar_chart_rounded, size: 18),
                label: const Text('Klinik Analitiği'),
                onPressed: () => context.push('/clinic/analytics'),
              ),
            if (user.isAdmin)
              ActionChip(
                avatar:
                    const Icon(Icons.admin_panel_settings_outlined, size: 18),
                label: const Text('Personel & Rol Yönetimi'),
                onPressed: () => context.push('/admin/users'),
              ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Yaklaşan Randevular',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton(
              onPressed: () => context.go('/appointments'),
              child: const Text('Tümünü Gör'),
            ),
          ],
        ),
        if (upcomingAppointments.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Yaklaşan randevu bulunmuyor.'),
            ),
          )
        else
          ...upcomingAppointments.take(4).map(
                (a) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    onTap: () => context.push('/appointments/${a.id}'),
                    leading: CircleAvatar(
                      backgroundColor: a.status.color.withValues(alpha: 0.14),
                      child: Icon(Icons.event, color: a.status.color),
                    ),
                    title: Text(
                      user.isDentist ? a.patientName : a.dentistName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${AppFormatters.dateTime(a.scheduledAt)} • ${a.clinicName}',
                    ),
                    trailing: StatusBadge(
                      label: a.status.label,
                      color: a.status.color,
                    ),
                  ),
                ),
              ),
      ],
    );
  }

  String _subtitleForRole(UserProfile user) {
    if (user.isAdmin) {
      return 'Klinik Müdürü görünümü: personel, rol matrisi, klinikler ve analitik raporları yönetin.';
    }
    if (user.isSecretary) {
      return 'Sekreter görünümü: randevuları onaylayın, taksit tahsilatlarını işleyin ve özet raporları izleyin.';
    }
    return 'Diş hekimi görünümü: bugünkü seanslarınızı ve hasta tedavi planlarınızı yönetin.';
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Icon(icon, size: 18, color: color),
                ],
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
