import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/odontogram_widget.dart';
import '../../widgets/tooth_logo.dart';

enum _TreatmentsTab { plans, teeth }

/// S10 & S11 — Patient Treatment Plans (Accordion Strip Cards) + Diş Şemam Tab
class TreatmentPlansScreen extends ConsumerStatefulWidget {
  const TreatmentPlansScreen({
    super.key,
    this.initialPlanId,
    this.openTeethTab = false,
  });

  final String? initialPlanId;
  final bool openTeethTab;

  @override
  ConsumerState<TreatmentPlansScreen> createState() =>
      _TreatmentPlansScreenState();
}

class _TreatmentPlansScreenState extends ConsumerState<TreatmentPlansScreen> {
  late _TreatmentsTab _activeTab =
      widget.openTeethTab ? _TreatmentsTab.teeth : _TreatmentsTab.plans;
  String? _expandedPlanId;
  bool _initializedExpansion = false;

  @override
  void initState() {
    super.initState();
    _expandedPlanId = widget.initialPlanId;
    if (widget.initialPlanId != null) {
      _initializedExpansion = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final plansAsync = ref.watch(treatmentPlansProvider);
    final paymentsAsync = ref.watch(paymentPlansProvider);
    final toothChartAsync = user != null
        ? ref.watch(toothChartProvider(user.id))
        : const AsyncValue<Map<int, ToothRecord>>.data({});

    final plans = plansAsync.valueOrNull ?? const <TreatmentPlan>[];
    final payments = paymentsAsync.valueOrNull ?? const <PaymentPlan>[];
    final paymentByPlanId = <String, PaymentPlan>{
      for (final pp in payments) pp.treatmentPlanId: pp,
    };

    if (!_initializedExpansion && plans.isNotEmpty) {
      _initializedExpansion = true;
      _expandedPlanId = plans.first.id;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 720;
    final hPad = isWide ? 28.0 : 16.0;

    return Scaffold(
      appBar: AppBar(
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
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ToothLogo(size: 30),
            SizedBox(width: 10),
            Text('DentaPlan'),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => context.push('/notifications'),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF16294A)
                      : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.skyAccent.withValues(alpha: 0.45),
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 21,
                      color: isDark
                          ? AppTheme.skyLight
                          : const Color(0xFF0284C7),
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
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(treatmentPlansProvider);
          ref.invalidate(paymentPlansProvider);
          if (user != null) {
            ref.invalidate(toothChartProvider(user.id));
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(hPad, 22, hPad, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header + Planlarım / Diş Şemam Toggle
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Text(
                    'Tedaviler',
                    style: TextStyle(
                      fontSize: isWide ? 24 : 21,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppTheme.midnightNavy,
                      letterSpacing: -0.3,
                    ),
                  ),
                  _TreatmentsToggle(
                    activeTab: _activeTab,
                    isDark: isDark,
                    onChanged: (tab) => setState(() {
                      _activeTab = tab;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              if (_activeTab == _TreatmentsTab.teeth)
                toothChartAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => _errorCard(
                    isDark,
                    err.toString(),
                    () {
                      if (user != null) {
                        ref.invalidate(toothChartProvider(user.id));
                      }
                    },
                  ),
                  data: (records) => OdontogramWidget(records: records),
                )
              else if (plansAsync.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (plansAsync.hasError)
                _errorCard(
                  isDark,
                  plansAsync.error.toString(),
                  () => ref.invalidate(treatmentPlansProvider),
                )
              else if (plans.isEmpty)
                _emptyCard(
                  isDark,
                  'Henüz kayıtlı tedavi planınız bulunmuyor.',
                )
              else
                Column(
                  children: List.generate(plans.length, (i) {
                    final plan = plans[i];
                    final isExpanded = _expandedPlanId == plan.id;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: i < plans.length - 1 ? 14 : 0,
                      ),
                      child: _AccordionPlanStripCard(
                        plan: plan,
                        paymentPlan: paymentByPlanId[plan.id],
                        isExpanded: isExpanded,
                        isDark: isDark,
                        onToggle: () => setState(() {
                          _expandedPlanId = isExpanded ? null : plan.id;
                        }),
                      ),
                    );
                  }),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyCard(bool isDark, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceSlate : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? AppTheme.skyLight.withValues(alpha: 0.2)
              : const Color(0xFFCBD5E1),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, color: AppTheme.mutedSlate),
      ),
    );
  }

  Widget _errorCard(bool isDark, String message, VoidCallback onRetry) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceSlate : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.errorRed.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          Text(
            message.replaceFirst('Exception: ', ''),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, color: Color(0xFFFECACA)),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Tekrar Dene'),
          ),
        ],
      ),
    );
  }
}

class _TreatmentsToggle extends StatelessWidget {
  const _TreatmentsToggle({
    required this.activeTab,
    required this.isDark,
    required this.onChanged,
  });

  final _TreatmentsTab activeTab;
  final bool isDark;
  final ValueChanged<_TreatmentsTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceSlate : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? AppTheme.skyLight.withValues(alpha: 0.22)
              : const Color(0xFFCBD5E1),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pill(
            label: 'Planlarım',
            selected: activeTab == _TreatmentsTab.plans,
            onTap: () => onChanged(_TreatmentsTab.plans),
          ),
          const SizedBox(width: 4),
          _pill(
            label: 'Diş Şemam',
            selected: activeTab == _TreatmentsTab.teeth,
            onTap: () => onChanged(_TreatmentsTab.teeth),
          ),
        ],
      ),
    );
  }

  Widget _pill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
                )
              : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected
                ? Colors.white
                : (isDark ? AppTheme.mutedSlate : const Color(0xFF475569)),
          ),
        ),
      ),
    );
  }
}

class _AccordionPlanStripCard extends StatelessWidget {
  const _AccordionPlanStripCard({
    required this.plan,
    required this.paymentPlan,
    required this.isExpanded,
    required this.isDark,
    required this.onToggle,
  });

  final TreatmentPlan plan;
  final PaymentPlan? paymentPlan;
  final bool isExpanded;
  final bool isDark;
  final VoidCallback onToggle;

  Color _statusBadgeColor(TreatmentPlanStatus status) {
    switch (status) {
      case TreatmentPlanStatus.proposed:
        return const Color(0xFFEF4444);
      case TreatmentPlanStatus.completed:
        return const Color(0xFF22C55E);
      case TreatmentPlanStatus.inProgress:
      case TreatmentPlanStatus.approved:
        return AppTheme.skyAccent;
      case TreatmentPlanStatus.cancelled:
        return const Color(0xFF94A3B8);
      case TreatmentPlanStatus.draft:
        return const Color(0xFF64748B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalSteps =
        plan.totalItemsCount > 0 ? plan.totalItemsCount : plan.items.length;
    final doneSteps = plan.completedItemsCount > 0
        ? plan.completedItemsCount
        : plan.items
            .where((i) => i.status == TreatmentItemStatus.completed)
            .length;
    final pct =
        totalSteps > 0 ? ((doneSteps / totalSteps) * 100).round().clamp(0, 100) : 0;
    final completedTotal = plan.items
        .where((i) => i.status == TreatmentItemStatus.completed)
        .fold<double>(0, (sum, i) => sum + i.unitPrice);
    final badgeColor = _statusBadgeColor(plan.status);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceSlate : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isExpanded
              ? AppTheme.skyAccent.withValues(alpha: 0.65)
              : (isDark
                  ? AppTheme.skyLight.withValues(alpha: 0.22)
                  : const Color(0xFFCBD5E1)),
          width: isExpanded ? 1.4 : 1.1,
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Strip (Design 1 look, clickable to expand/collapse)
            InkWell(
              onTap: onToggle,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left Cobalt-to-Ice-Blue % Progress Block
                    Container(
                      width: 96,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 16,
                      ),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '%$pct',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$doneSteps/$totalSteps adım',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Middle Summary + Right Expand Chevron
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 5,
                                    children: [
                                      Text(
                                        plan.title,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? Colors.white
                                              : AppTheme.midnightNavy,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              badgeColor.withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: badgeColor
                                                .withValues(alpha: 0.55),
                                          ),
                                        ),
                                        child: Text(
                                          plan.status.label,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: badgeColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    completedTotal > 0
                                        ? '${plan.dentistName.isNotEmpty ? plan.dentistName : 'Diş Hekimi'} · ${AppFormatters.currency(completedTotal)}'
                                        : (plan.dentistName.isNotEmpty
                                            ? plan.dentistName
                                            : 'Diş Hekimi'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? AppTheme.skyLight
                                          : const Color(0xFF0284C7),
                                    ),
                                  ),
                                  if (plan.clinicName.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      plan.clinicName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.mutedSlate,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            AnimatedRotation(
                              turns: isExpanded ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 180),
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 24,
                                color: isExpanded
                                    ? AppTheme.skyLight
                                    : AppTheme.mutedSlate,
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

            // Expanded Body: Itemized Procedure & Price Breakdown + Read-Only Payment/Installment Info
            if (isExpanded) ...[
              Divider(
                height: 1,
                color: isDark
                    ? AppTheme.skyLight.withValues(alpha: 0.18)
                    : const Color(0xFFE2E8F0),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (plan.summary.trim().isNotEmpty) ...[
                      Text(
                        plan.summary.trim(),
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF475569),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: pct / 100,
                        minHeight: 7,
                        backgroundColor: isDark
                            ? const Color(0xFF0C1526)
                            : const Color(0xFFE2E8F0),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.skyAccent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section 1: Itemized Steps & Where Money Goes
                    Text(
                      'İşlem Adımları ve Ücret Dökümü',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (plan.items.isEmpty)
                      const Text(
                        'Bu plan için henüz işlem adımı eklenmemiş.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.mutedSlate,
                        ),
                      )
                    else
                      ...plan.items.map((item) => _buildStepRow(item)),

                    // Section 2: Read-Only Payment & Installment Overview (only after at least 1 step is performed)
                    if (doneSteps > 0 && paymentPlan != null) ...[
                      const SizedBox(height: 16),
                      _buildPaymentBreakdown(paymentPlan!),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStepRow(TreatmentItem item) {
    final isDone = item.status == TreatmentItemStatus.completed;
    final subParts = <String>[
      if (item.toothNumber != null) 'Diş #${item.toothNumber}',
      item.status.label,
      if (item.dentistNote.trim().isNotEmpty) item.dentistNote.trim(),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF101B32) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? AppTheme.skyLight.withValues(alpha: 0.16)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDone
                  ? const Color(0xFF22C55E).withValues(alpha: 0.16)
                  : AppTheme.skyAccent.withValues(alpha: 0.14),
              border: Border.all(
                color: isDone
                    ? const Color(0xFF22C55E).withValues(alpha: 0.55)
                    : AppTheme.skyLight.withValues(alpha: 0.35),
              ),
            ),
            child: isDone
                ? const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: Color(0xFF4ADE80),
                  )
                : Text(
                    '${item.stepOrder}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.skyLight,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.procedureName,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppTheme.midnightNavy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subParts.join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.mutedSlate,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            AppFormatters.currency(item.unitPrice),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isDone
                  ? (isDark ? AppTheme.skyLight : const Color(0xFF0284C7))
                  : AppTheme.mutedSlate,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentBreakdown(PaymentPlan pp) {
    final paidCount =
        pp.installments.where((i) => i.status == InstallmentStatus.paid).length;
    final totalCount =
        pp.installments.isNotEmpty ? pp.installments.length : pp.installmentCount;
    final isInstallmentPlan = totalCount > 1;
    final allEqual = isInstallmentPlan &&
        pp.installments.length > 1 &&
        pp.installments
            .every((i) => (i.amount - pp.installments.first.amount).abs() < 1);

    final singleMethod = (!isInstallmentPlan && pp.installments.isNotEmpty)
        ? pp.installments.first.paymentMethod?.label
        : null;

    final badgeLabel = !isInstallmentPlan
        ? (singleMethod != null ? 'Peşin Ödeme · $singleMethod' : 'Peşin Ödeme')
        : allEqual
            ? '$totalCount Eşit Taksit × ${AppFormatters.currency(pp.installments.first.amount)}'
            : '$totalCount Taksit ($paidCount/$totalCount ödendi)';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.iceBlue.withValues(alpha: isDark ? 0.1 : 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.skyAccent.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              Text(
                isInstallmentPlan
                    ? 'Bu Planın Taksit ve Ödeme Özeti'
                    : 'Bu Planın Ödeme Özeti',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppTheme.midnightNavy,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.skyAccent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _moneyMetric(
                  label: 'Toplam',
                  value: AppFormatters.currency(pp.totalAmount),
                  valueColor: isDark ? Colors.white : AppTheme.midnightNavy,
                ),
              ),
              Expanded(
                child: _moneyMetric(
                  label: 'Ödenen',
                  value: AppFormatters.currency(pp.paidAmount),
                  valueColor: const Color(0xFF4ADE80),
                ),
              ),
              Expanded(
                child: _moneyMetric(
                  label: 'Kalan',
                  value: AppFormatters.currency(pp.remainingAmount),
                  valueColor:
                      isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
                ),
              ),
            ],
          ),
          if (isInstallmentPlan && pp.installments.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(
              height: 1,
              color: AppTheme.skyLight.withValues(alpha: 0.18),
            ),
            const SizedBox(height: 8),
            ...pp.installments.map((inst) {
              final isPaid = inst.status == InstallmentStatus.paid;
              final isOverdue = !isPaid && inst.isOverdue;
              final stColor = isPaid
                  ? const Color(0xFF22C55E)
                  : isOverdue
                      ? const Color(0xFFEF4444)
                      : AppTheme.mutedSlate;
              final stLabel = isPaid
                  ? 'Ödendi'
                  : isOverdue
                      ? 'Gecikti'
                      : 'Bekliyor';

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${inst.installmentNumber}. Taksit · ${AppFormatters.date(inst.dueDate)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF334155),
                        ),
                      ),
                    ),
                    Text(
                      AppFormatters.currency(inst.amount),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppTheme.midnightNavy,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      stLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: stColor,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _moneyMetric({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppTheme.mutedSlate),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
