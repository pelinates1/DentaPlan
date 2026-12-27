import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../repositories/admin_repository.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/denta_app_bar.dart';
import '../../widgets/status_badge.dart';

/// Admin Center Screen — Raporlar & Analitik (12-Month Revenue + Category Stats + Last 7 Days Audits)
class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen> {
  /// 'year' for full 12 months, or 'month:<1..12>' for a specific month of current year.
  String _selectedPeriod = 'year';

  static const List<String> _monthShort = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];

  static const List<String> _monthFull = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  Color _parseHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final val = int.tryParse('FF$cleaned', radix: 16);
      if (val != null) return Color(val);
    }
    return AppTheme.skyAccent;
  }

  String _describeAudit(AuditLog log) {
    final m = log.metadata;
    switch (log.action) {
      case 'payment.recorded':
        final amt = (m['amount'] as num?)?.toDouble() ?? 0;
        final method = PaymentMethod.fromCode(m['method'] as String?)?.label ??
            (m['method']?.toString() ?? '');
        return '${AppFormatters.currency(amt)}${method.isNotEmpty ? ' ($method)' : ''} tahsilat kaydedildi';
      case 'payment_plan.created':
        final cnt = (m['installment_count'] as num?)?.toInt() ?? 1;
        final amt = (m['total_amount'] as num?)?.toDouble() ?? 0;
        return '${cnt <= 1 ? 'Peşin' : '$cnt taksitli'} ödeme planı oluşturuldu (${AppFormatters.currency(amt)})';
      case 'staff.created':
        final name = m['full_name']?.toString() ?? '';
        final role = m['role'] == 'secretary' ? 'Sekreter' : 'Diş Hekimi';
        return '${name.isNotEmpty ? name : 'Yeni personel'} ($role) kurumsal hesap olarak eklendi';
      case 'staff.deleted':
        final name = m['full_name']?.toString() ?? '';
        return '${name.isNotEmpty ? name : 'Personel'} hesabı kalıcı olarak silindi';
      case 'user.status_changed':
        final active = m['new_status'] == 'active';
        return active
            ? 'Personel hesabı aktif edildi'
            : 'Personel hesabı pasife alındı';
      case 'procedure.price_updated':
        final name = m['name']?.toString() ?? 'İşlem';
        final np = (m['new_price'] as num?)?.toDouble() ?? 0;
        return '$name ücreti ${AppFormatters.currency(np)} olarak güncellendi';
      case 'procedure.created':
        final name = m['name']?.toString() ?? 'İşlem';
        final pr = (m['price'] as num?)?.toDouble() ?? 0;
        return '$name (${AppFormatters.currency(pr)}) resmi tarifeye eklendi';
      case 'procedure.deleted':
        final name = m['name']?.toString() ?? 'İşlem';
        return '$name ücret tarifesinden kaldırıldı';
      default:
        return log.action;
    }
  }

  String _formatAuditTime(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final diff = now.difference(local);
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      return 'Bugün ${DateFormat('HH:mm', 'tr_TR').format(local)}';
    }
    if (diff.inDays < 7 && diff.inDays >= 1) {
      return '${diff.inDays} gün önce';
    }
    return DateFormat('d MMM HH:mm', 'tr_TR').format(local);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();
    final year = now.year;

    final adminUser = ref.watch(currentUserProvider).valueOrNull;
    final myClinicId = adminUser?.clinicId;
    final hasClinicScope = myClinicId != null && myClinicId.isNotEmpty;

    final analyticsAsync = ref.watch(clinicAnalyticsProvider);
    final paymentsAsync = ref.watch(paymentPlansProvider);
    final treatmentPlansAsync = ref.watch(treatmentPlansProvider);
    final appointmentsAsync = ref.watch(appointmentsProvider);
    final staffAsync = ref.watch(staffMembersProvider);
    final auditsAsync = ref.watch(weeklyAuditLogsProvider);

    final analytics = analyticsAsync.valueOrNull ?? const ClinicAnalyticsSummary();
    final rawPayments = paymentsAsync.valueOrNull ?? const <PaymentPlan>[];
    final rawTreatmentPlans =
        treatmentPlansAsync.valueOrNull ?? const <TreatmentPlan>[];
    final rawAppointments =
        appointmentsAsync.valueOrNull ?? const <Appointment>[];
    final rawStaff = staffAsync.valueOrNull ?? const <StaffMember>[];
    final audits = auditsAsync.valueOrNull ?? const <AuditLog>[];

    final payments = hasClinicScope
        ? rawPayments
            .where((p) => p.clinicId.isEmpty || p.clinicId == myClinicId)
            .toList()
        : rawPayments;
    final treatmentPlans = hasClinicScope
        ? rawTreatmentPlans.where((t) => t.clinicId == myClinicId).toList()
        : rawTreatmentPlans;
    final appointments = hasClinicScope
        ? rawAppointments.where((a) => a.clinicId == myClinicId).toList()
        : rawAppointments;
    final staff = hasClinicScope
        ? rawStaff.where((s) => s.clinicId == myClinicId).toList()
        : rawStaff;

    // Compute real 12-month revenue array for current year from paid installments
    final monthlyRevenue = List<double>.filled(12, 0);
    for (final plan in payments) {
      for (final inst in plan.installments) {
        if (inst.status != InstallmentStatus.paid) continue;
        final dt = (inst.paidAt ?? inst.dueDate).toLocal();
        if (dt.year == year) {
          monthlyRevenue[dt.month - 1] += inst.paidAmount > 0
              ? inst.paidAmount
              : inst.amount;
        }
      }
    }

    int? focusedMonth;
    if (_selectedPeriod.startsWith('month:')) {
      focusedMonth = int.tryParse(_selectedPeriod.split(':').last);
    }

    final double periodRevenue;
    if (focusedMonth != null) {
      periodRevenue = monthlyRevenue[focusedMonth - 1];
    } else {
      final sumYear = monthlyRevenue.fold<double>(0, (s, v) => s + v);
      periodRevenue = sumYear > 0 ? sumYear : analytics.totalRevenue;
    }

    final periodAppts = focusedMonth == null
        ? appointments.where((a) => a.scheduledAt.toLocal().year == year).toList()
        : appointments
            .where((a) =>
                a.scheduledAt.toLocal().year == year &&
                a.scheduledAt.toLocal().month == focusedMonth)
            .toList();

    final useFallbackAnalytics = focusedMonth == null && appointments.isEmpty;
    final completedCount = useFallbackAnalytics
        ? analytics.completedAppointments
        : periodAppts
            .where((a) => a.status == AppointmentStatus.completed)
            .length;
    final totalApptCount =
        useFallbackAnalytics ? analytics.totalAppointments : periodAppts.length;
    final completionPct = totalApptCount > 0
        ? ((completedCount / totalApptCount) * 100).round()
        : 0;

    final activeDentists =
        staff.where((s) => s.isDentist && s.isActive).length;
    final activeSecretaries =
        staff.where((s) => s.isSecretary && s.isActive).length;

    // Match Secretary Ödemeler exact formula:
    // started payment plans' remaining + started treatment plans without payment plan yet
    final tpById = {for (final tp in treatmentPlans) tp.id: tp};
    final existingPpTpIds = payments.map((pp) => pp.treatmentPlanId).toSet();
    double computedPending = 0;
    for (final pp in payments) {
      final tp = tpById[pp.treatmentPlanId];
      if (tp != null &&
          tp.completedItemsCount == 0 &&
          !tp.items.any((i) => i.status == TreatmentItemStatus.completed)) {
        continue;
      }
      computedPending += pp.remainingAmount;
    }
    for (final tp in treatmentPlans) {
      if (existingPpTpIds.contains(tp.id)) continue;
      final hasDone = tp.completedItemsCount > 0 ||
          tp.items.any((i) => i.status == TreatmentItemStatus.completed);
      if (!hasDone || tp.status == TreatmentPlanStatus.cancelled) continue;
      final total = tp.totalCost > 0
          ? tp.totalCost
          : tp.items.fold<double>(0, (s, i) => s + i.unitPrice);
      if (total > 0) computedPending += total;
    }
    final pendingReceivables =
        (payments.isNotEmpty || treatmentPlans.isNotEmpty)
            ? computedPending
            : analytics.pendingReceivables;

    final isWide = MediaQuery.sizeOf(context).width >= 860;
    final hPad = isWide ? 28.0 : 16.0;

    // Build dropdown options: full year + current month + previous 2 months
    final periodItems = <DropdownMenuItem<String>>[
      DropdownMenuItem(
        value: 'year',
        child: Text('$year Yılı (12 Ay)'),
      ),
      for (int m = now.month; m >= 1 && m >= now.month - 2; m--)
        DropdownMenuItem(
          value: 'month:$m',
          child: Text('${_monthFull[m - 1]} $year'),
        ),
    ];

    Widget kpiCard({
      required String label,
      required String value,
      required String sub,
      required Color valueColor,
    }) {
      return Container(
        padding: EdgeInsets.all(isWide ? 16 : 14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceSlate : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark
                ? AppTheme.skyLight.withValues(alpha: 0.22)
                : const Color(0xFFCBD5E1),
          ),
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
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.mutedSlate,
              ),
            ),
          ],
        ),
      );
    }

    final maxMonthVal = monthlyRevenue.fold<double>(0, (m, v) => v > m ? v : m);
    final chartMaxY = maxMonthVal <= 0 ? 10000.0 : (maxMonthVal * 1.25);

    Widget revenueChartPanel() {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceSlate : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark
                ? AppTheme.skyLight.withValues(alpha: 0.22)
                : const Color(0xFFCBD5E1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  'Yıllık Gelir Grafiği (12 Ay)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Ocak – Aralık $year',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.mutedSlate,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: isWide ? 560 : 480,
                height: 205,
                child: BarChart(
                  BarChartData(
                    maxY: chartMaxY,
                    minY: 0,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: chartMaxY / 4,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: isDark
                            ? AppTheme.skyLight.withValues(alpha: 0.1)
                            : const Color(0xFFE2E8F0),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => isDark
                            ? const Color(0xFF0E1A30)
                            : AppTheme.midnightNavy,
                        getTooltipItem: (group, _, rod, _) {
                          final idx = group.x;
                          return BarTooltipItem(
                            '${_monthFull[idx]}\n${AppFormatters.currency(rod.toY)}',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 44,
                          getTitlesWidget: (val, _) {
                            if (val == 0) {
                              return const Text(
                                '₺0',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.mutedSlate,
                                ),
                              );
                            }
                            final label = val >= 1000
                                ? '${(val / 1000).toStringAsFixed(0)}B'
                                : val.toStringAsFixed(0);
                            return Text(
                              label,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.mutedSlate,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 24,
                          getTitlesWidget: (val, _) {
                            final i = val.toInt();
                            if (i < 0 || i > 11) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                _monthShort[i],
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: (focusedMonth == null ||
                                          focusedMonth == i + 1)
                                      ? (isDark
                                          ? AppTheme.skyLight
                                          : AppTheme.midnightNavy)
                                      : AppTheme.mutedSlate,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(12, (i) {
                      final dimmed =
                          focusedMonth != null && focusedMonth != i + 1;
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: monthlyRevenue[i],
                            width: 18,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: dimmed
                                  ? [
                                      AppTheme.cobaltBlue.withValues(alpha: 0.3),
                                      AppTheme.skyAccent.withValues(alpha: 0.3),
                                    ]
                                  : const [
                                      AppTheme.cobaltBlue,
                                      AppTheme.skyAccent,
                                    ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget categoryPanel() {
      final cats = analytics.categoryBreakdown;
      final maxCat = cats.fold<int>(1, (m, c) => c.itemCount > m ? c.itemCount : m);
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceSlate : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark
                ? AppTheme.skyLight.withValues(alpha: 0.22)
                : const Color(0xFFCBD5E1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tedavi Kategorisi Dağılımı',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Text(
                  'İşlem Adedi',
                  style: TextStyle(fontSize: 11.5, color: AppTheme.mutedSlate),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (cats.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    'Henüz kategori verisi bulunmuyor.',
                    style: TextStyle(color: AppTheme.mutedSlate, fontSize: 13),
                  ),
                ),
              )
            else
              ...cats.map((c) {
                final ratio = (c.itemCount / maxCat).clamp(0.0, 1.0);
                final barColor = _parseHex(c.colorHex);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              c.categoryName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${c.itemCount} işlem',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.mutedSlate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                          backgroundColor: isDark
                              ? const Color(0xFF0E1A30)
                              : const Color(0xFFE2E8F0),
                          valueColor: AlwaysStoppedAnimation<Color>(barColor),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: const DentaAppBar(automaticallyImplyLeading: false),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(clinicAnalyticsProvider);
          ref.invalidate(paymentPlansProvider);
          ref.invalidate(treatmentPlansProvider);
          ref.invalidate(appointmentsProvider);
          ref.invalidate(staffMembersProvider);
          ref.invalidate(weeklyAuditLogsProvider);
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 30),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Text(
                  'Raporlar & Analitik',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.surfaceSlate : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? AppTheme.skyLight.withValues(alpha: 0.25)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedPeriod,
                      dropdownColor:
                          isDark ? AppTheme.midnightNavy : Colors.white,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      items: periodItems,
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedPeriod = v);
                      },
                    ),
                  ),
                ),
              ],
            ),

            if (analyticsAsync.hasError) ...[
              const SizedBox(height: 12),
              AuthAlertBanner(
                message: 'Rapor verileri yüklenemedi: ${analyticsAsync.error}',
              ),
            ],
            const SizedBox(height: 16),

            // 4 KPI Cards (4-in-row on Web, 2x2 on Mobile)
            if (isWide)
              Row(
                children: [
                  Expanded(
                    child: kpiCard(
                      label: 'Tahsil Edilen Gelir',
                      value: AppFormatters.currency(periodRevenue),
                      sub: 'Onaylı kasa girişi',
                      valueColor: const Color(0xFF22C55E),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: kpiCard(
                      label: 'Bekleyen Alacak',
                      value: AppFormatters.currency(pendingReceivables),
                      sub: 'Açık taksit & peşin',
                      valueColor: isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: kpiCard(
                      label: 'Randevu Performansı',
                      value: '$completedCount / $totalApptCount',
                      sub: '%$completionPct tamamlama',
                      valueColor: isDark ? Colors.white : AppTheme.midnightNavy,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: kpiCard(
                      label: 'Aktif Personel',
                      value: '${activeDentists + activeSecretaries}',
                      sub: '$activeDentists Hekim · $activeSecretaries Sekreter',
                      valueColor: const Color(0xFFF59E0B),
                    ),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: kpiCard(
                          label: 'Tahsil Edilen Gelir',
                          value: AppFormatters.currency(periodRevenue),
                          sub: 'Onaylı kasa girişi',
                          valueColor: const Color(0xFF22C55E),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: kpiCard(
                          label: 'Bekleyen Alacak',
                          value: AppFormatters.currency(pendingReceivables),
                          sub: 'Açık taksit & peşin',
                          valueColor:
                              isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: kpiCard(
                          label: 'Randevu Performansı',
                          value: '$completedCount / $totalApptCount',
                          sub: '%$completionPct tamamlama',
                          valueColor:
                              isDark ? Colors.white : AppTheme.midnightNavy,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: kpiCard(
                          label: 'Aktif Personel',
                          value: '${activeDentists + activeSecretaries}',
                          sub: '$activeDentists Hekim · $activeSecretaries Sekreter',
                          valueColor: const Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            const SizedBox(height: 16),

            // 12-Month Bar Chart + Category Breakdown
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 14, child: revenueChartPanel()),
                  const SizedBox(width: 14),
                  Expanded(flex: 10, child: categoryPanel()),
                ],
              )
            else ...[
              revenueChartPanel(),
              const SizedBox(height: 14),
              categoryPanel(),
            ],
            const SizedBox(height: 16),

            // Last 7 Days Audit Logs
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.surfaceSlate : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark
                      ? AppTheme.skyLight.withValues(alpha: 0.22)
                      : const Color(0xFFCBD5E1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Son Denetim Kayıtları',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const StatusBadge(
                        label: 'Son 7 Gün',
                        color: AppTheme.skyAccent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (auditsAsync.isLoading && audits.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.skyAccent,
                        ),
                      ),
                    )
                  else if (audits.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'Son 7 gün içinde kayıtlı işlem bulunmuyor.',
                          style: TextStyle(
                            color: AppTheme.mutedSlate,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    )
                  else
                    ...audits.map(
                      (log) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF0E1A30)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: isDark
                                ? AppTheme.skyLight.withValues(alpha: 0.14)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _describeAudit(log),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    log.actorName,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.mutedSlate,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _formatAuditTime(log.createdAt),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.mutedSlate,
                              ),
                            ),
                          ],
                        ),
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
}
