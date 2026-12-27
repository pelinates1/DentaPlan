import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/denta_app_bar.dart';
import '../../widgets/status_badge.dart';

enum _SecretaryPayFilter { open, completed }

class _BillingEntry {
  const _BillingEntry({
    required this.keyId,
    required this.patientId,
    required this.patientName,
    required this.title,
    required this.totalAmount,
    required this.paidAmount,
    this.paymentPlan,
    this.treatmentPlan,
  });

  final String keyId;
  final String patientId;
  final String patientName;
  final String title;
  final double totalAmount;
  final double paidAmount;
  final PaymentPlan? paymentPlan;
  final TreatmentPlan? treatmentPlan;

  double get remaining => (totalAmount - paidAmount).clamp(0, totalAmount);
  bool get needsPlan => paymentPlan == null;
  bool get isCompleted => !needsPlan && remaining <= 0;

  DateTime? get completedAt {
    final pp = paymentPlan;
    if (pp == null) return null;
    DateTime? latest;
    for (final inst in pp.installments) {
      final dt = inst.paidAt?.toLocal() ?? inst.dueDate.toLocal();
      if (latest == null || dt.isAfter(latest)) latest = dt;
    }
    return latest;
  }
}

class _PatientBillingGroup {
  const _PatientBillingGroup({
    required this.groupKey,
    required this.patientName,
    required this.entries,
  });

  final String groupKey;
  final String patientName;
  final List<_BillingEntry> entries;

  double get totalAmount =>
      entries.fold<double>(0, (sum, e) => sum + e.totalAmount);
  double get paidAmount =>
      entries.fold<double>(0, (sum, e) => sum + e.paidAmount);
  double get remaining =>
      entries.fold<double>(0, (sum, e) => sum + e.remaining);
  int get needsPlanCount => entries.where((e) => e.needsPlan).length;
  bool get hasNeedsPlan => needsPlanCount > 0;
  bool get isCompleted => entries.every((e) => e.isCompleted);
}

/// Secretary Page 2 (S14) — Ödemeler & Vezne (Peşin / Eşit Taksit Planı & Tahsilat)
class SecretaryPaymentsScreen extends ConsumerStatefulWidget {
  const SecretaryPaymentsScreen({super.key});

  @override
  ConsumerState<SecretaryPaymentsScreen> createState() =>
      _SecretaryPaymentsScreenState();
}

class _SecretaryPaymentsScreenState
    extends ConsumerState<SecretaryPaymentsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  _SecretaryPayFilter _filter = _SecretaryPayFilter.open;
  String? _expandedKey;
  String? _alertMessage;
  bool _alertIsSuccess = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCreatePlanDialog(_BillingEntry entry) async {
    final tp = entry.treatmentPlan;
    if (tp == null) return;
    int pickedCount = 1;
    bool saving = false;
    String? dialogError;

    const options = [1, 2, 3, 4, 6];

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
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Ödeme Şekli Belirle — ${entry.patientName}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${entry.title} · Toplam ${AppFormatters.currency(entry.totalAmount)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 10),
                        AuthAlertBanner(
                          message: dialogError!,
                          onDismissed: () =>
                              setDialogState(() => dialogError = null),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: options.map((count) {
                          final active = pickedCount == count;
                          final perInst = entry.totalAmount / count;
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                setDialogState(() => pickedCount = count),
                            child: Container(
                              width: 122,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? AppTheme.iceBlue.withValues(alpha: 0.2)
                                    : (isDark
                                        ? const Color(0xFF101B32)
                                        : const Color(0xFFF8FAFC)),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: active
                                      ? AppTheme.skyAccent
                                      : (isDark
                                          ? AppTheme.skyLight
                                              .withValues(alpha: 0.2)
                                          : const Color(0xFFCBD5E1)),
                                  width: active ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    count == 1 ? 'Peşin' : '$count Taksit',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: active
                                          ? (isDark
                                              ? AppTheme.skyLight
                                              : const Color(0xFF0284C7))
                                          : (isDark
                                              ? Colors.white
                                              : AppTheme.midnightNavy),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    AppFormatters.currency(perInst),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.mutedSlate,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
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
                                    setDialogState(() {
                                      saving = true;
                                      dialogError = null;
                                    });
                                    try {
                                      await ref
                                          .read(paymentRepositoryProvider)
                                          .createPaymentPlanForTreatment(
                                            treatmentPlanId: tp.id,
                                            installmentCount: pickedCount,
                                          );
                                      ref.invalidate(paymentPlansProvider);
                                      ref.invalidate(treatmentPlansProvider);
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      if (mounted) {
                                        setState(() {
                                          _alertMessage =
                                              '${entry.patientName} için ${pickedCount == 1 ? 'Peşin Ödeme' : '$pickedCount Eşit Taksit'} planı oluşturuldu.';
                                          _alertIsSuccess = true;
                                        });
                                      }
                                    } catch (e) {
                                      setDialogState(() {
                                        saving = false;
                                        dialogError = e.toString();
                                      });
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(124, 42),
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
                                : const Text('Oluştur'),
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
  }

  Future<void> _openCollectDialog({
    required _BillingEntry entry,
    required PaymentInstallment inst,
    required bool isSinglePayment,
  }) async {
    PaymentMethod pickedMethod = PaymentMethod.card;
    bool saving = false;
    String? dialogError;

    const methods = [
      PaymentMethod.cash,
      PaymentMethod.card,
      PaymentMethod.bankTransfer,
    ];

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
                constraints: const BoxConstraints(maxWidth: 430),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Ödeme Al — ${entry.patientName}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${entry.title} · ${isSinglePayment ? 'Peşin Ödeme' : '${inst.installmentNumber}. Taksit'} (${AppFormatters.currency(inst.amount)})',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 10),
                        AuthAlertBanner(
                          message: dialogError!,
                          onDismissed: () =>
                              setDialogState(() => dialogError = null),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: methods.map((m) {
                          final active = pickedMethod == m;
                          return InkWell(
                            borderRadius: BorderRadius.circular(11),
                            onTap: () =>
                                setDialogState(() => pickedMethod = m),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? AppTheme.iceBlue.withValues(alpha: 0.2)
                                    : (isDark
                                        ? const Color(0xFF101B32)
                                        : const Color(0xFFF8FAFC)),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: active
                                      ? AppTheme.skyAccent
                                      : (isDark
                                          ? AppTheme.skyLight
                                              .withValues(alpha: 0.2)
                                          : const Color(0xFFCBD5E1)),
                                  width: active ? 1.5 : 1,
                                ),
                              ),
                              child: Text(
                                m.label,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: active
                                      ? (isDark
                                          ? AppTheme.skyLight
                                          : const Color(0xFF0284C7))
                                      : (isDark
                                          ? Colors.white
                                          : AppTheme.midnightNavy),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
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
                                    setDialogState(() {
                                      saving = true;
                                      dialogError = null;
                                    });
                                    try {
                                      await ref
                                          .read(paymentRepositoryProvider)
                                          .recordInstallmentPayment(
                                            installmentId: inst.id,
                                            method: pickedMethod,
                                          );
                                      ref.invalidate(paymentPlansProvider);
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      if (mounted) {
                                        setState(() {
                                          _alertMessage =
                                              '${entry.patientName} için ${AppFormatters.currency(inst.amount)} (${pickedMethod.label}) tahsil edildi.';
                                          _alertIsSuccess = true;
                                        });
                                      }
                                    } catch (e) {
                                      setDialogState(() {
                                        saving = false;
                                        dialogError = e.toString();
                                      });
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(145, 42),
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
                                : const Text('Ödemeyi Onayla'),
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
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final myClinicId = user?.clinicId;
    final paymentsAsync = ref.watch(paymentPlansProvider);
    final plansAsync = ref.watch(treatmentPlansProvider);

    final rawPayments = paymentsAsync.valueOrNull ?? const <PaymentPlan>[];
    final rawTreatments = plansAsync.valueOrNull ?? const <TreatmentPlan>[];

    final paymentPlans = (myClinicId != null && myClinicId.isNotEmpty)
        ? rawPayments
            .where((pp) => pp.clinicId.isEmpty || pp.clinicId == myClinicId)
            .toList()
        : rawPayments;
    final treatmentPlans = (myClinicId != null && myClinicId.isNotEmpty)
        ? rawTreatments.where((tp) => tp.clinicId == myClinicId).toList()
        : rawTreatments;

    final treatmentById = {for (final tp in treatmentPlans) tp.id: tp};
    final existingTreatmentIds =
        paymentPlans.map((pp) => pp.treatmentPlanId).toSet();

    final entries = <_BillingEntry>[];

    // 1) Existing payment plans whose treatment has at least 1 completed step
    for (final pp in paymentPlans) {
      final tp = treatmentById[pp.treatmentPlanId];
      if (tp != null &&
          tp.completedItemsCount == 0 &&
          !tp.items.any((i) => i.status == TreatmentItemStatus.completed)) {
        continue;
      }
      entries.add(
        _BillingEntry(
          keyId: 'pp-${pp.id}',
          patientId: pp.patientId.isNotEmpty
              ? pp.patientId
              : (tp?.patientId ?? pp.patientName.toLowerCase()),
          patientName: pp.patientName.isNotEmpty
              ? pp.patientName
              : (tp?.patientName ?? 'Hasta'),
          title: pp.treatmentTitle.isNotEmpty
              ? pp.treatmentTitle
              : (tp?.title ?? 'Tedavi Planı'),
          totalAmount: pp.totalAmount,
          paidAmount: pp.paidAmount,
          paymentPlan: pp,
          treatmentPlan: tp,
        ),
      );
    }

    // 2) Treatment plans with >=1 completed step that don't have a payment plan yet
    for (final tp in treatmentPlans) {
      if (existingTreatmentIds.contains(tp.id)) continue;
      final hasDone = tp.completedItemsCount > 0 ||
          tp.items.any((i) => i.status == TreatmentItemStatus.completed);
      if (!hasDone || tp.status == TreatmentPlanStatus.cancelled) continue;
      final computedTotal = tp.totalCost > 0
          ? tp.totalCost
          : tp.items.fold<double>(0, (s, i) => s + i.unitPrice);
      if (computedTotal <= 0) continue;

      entries.add(
        _BillingEntry(
          keyId: 'tp-${tp.id}',
          patientId: tp.patientId.isNotEmpty
              ? tp.patientId
              : tp.patientName.toLowerCase(),
          patientName: tp.patientName.isNotEmpty ? tp.patientName : 'Hasta',
          title: tp.title,
          totalAmount: computedTotal,
          paidAmount: 0,
          treatmentPlan: tp,
        ),
      );
    }

    final totalRemaining = entries.fold<double>(
      0,
      (sum, e) => sum + e.remaining,
    );

    final now = DateTime.now();
    final rawMonth = DateFormat('MMMM', 'tr_TR').format(now);
    final monthLabel = rawMonth.isNotEmpty
        ? '${rawMonth[0].toUpperCase()}${rawMonth.substring(1)}'
        : '';

    final openEntries = entries.where((e) => !e.isCompleted).toList();
    final doneEntries = entries.where((e) {
      if (!e.isCompleted) return false;
      final dt = e.completedAt;
      return dt != null && dt.year == now.year && dt.month == now.month;
    }).toList();
    final totalCompletedAmount = doneEntries.fold<double>(
      0,
      (sum, e) => sum + e.totalAmount,
    );

    List<_PatientBillingGroup> buildGroups(List<_BillingEntry> source) {
      final grouped = <String, List<_BillingEntry>>{};
      for (final e in source) {
        final key =
            e.patientId.isNotEmpty ? e.patientId : e.patientName.toLowerCase();
        grouped.putIfAbsent(key, () => []).add(e);
      }
      final result = grouped.entries.map((kv) {
        final list = List<_BillingEntry>.from(kv.value)
          ..sort((a, b) {
            if (a.needsPlan != b.needsPlan) return a.needsPlan ? -1 : 1;
            return b.remaining.compareTo(a.remaining);
          });
        return _PatientBillingGroup(
          groupKey: kv.key,
          patientName: list.first.patientName,
          entries: list,
        );
      }).toList()
        ..sort((a, b) {
          if (a.hasNeedsPlan != b.hasNeedsPlan) return a.hasNeedsPlan ? -1 : 1;
          return b.remaining.compareTo(a.remaining);
        });
      return result;
    }

    final query = _searchCtrl.text.trim().toLowerCase();
    final baseEntries =
        _filter == _SecretaryPayFilter.open ? openEntries : doneEntries;
    final filteredEntries = query.isEmpty
        ? baseEntries
        : baseEntries
            .where((e) =>
                e.patientName.toLowerCase().contains(query) ||
                e.title.toLowerCase().contains(query))
            .toList();
    final shownGroups = buildGroups(filteredEntries);

    final isWide = MediaQuery.sizeOf(context).width >= 820;
    final hPad = isWide ? 28.0 : 16.0;

    Widget statCard({
      required String label,
      required String value,
      required Color color,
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
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: active
                      ? (isDark ? AppTheme.skyLight : const Color(0xFF0369A1))
                      : theme.colorScheme.onSurfaceVariant,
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
                  color: color,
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
          ref.invalidate(paymentPlansProvider);
          ref.invalidate(treatmentPlansProvider);
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 30),
          children: [
            Text(
              'Ödemeler',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),

            // 2 Clickable Summary Cards (Open vs Completed)
            Row(
              children: [
                Expanded(
                  child: statCard(
                    label: 'Ödeme Bekleyenler',
                    value: AppFormatters.currency(totalRemaining),
                    color: isDark ? AppTheme.skyLight : AppTheme.midnightNavy,
                    active: _filter == _SecretaryPayFilter.open,
                    onTap: () =>
                        setState(() => _filter = _SecretaryPayFilter.open),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: statCard(
                    label: 'Tamamlananlar ($monthLabel)',
                    value: AppFormatters.currency(totalCompletedAmount),
                    color: const Color(0xFF22C55E),
                    active: _filter == _SecretaryPayFilter.completed,
                    onTap: () => setState(
                      () => _filter = _SecretaryPayFilter.completed,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Search Box
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Hasta veya tedavi ara...',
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
            const SizedBox(height: 16),

            if ((paymentsAsync.isLoading || plansAsync.isLoading) &&
                entries.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 56),
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.skyAccent),
                ),
              )
            else if (shownGroups.isEmpty)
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
                    _filter == _SecretaryPayFilter.open
                        ? 'Ödeme bekleyen kayıt bulunmuyor.'
                        : '$monthLabel ayında tamamlanmış ödeme kaydı bulunmuyor.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              ...shownGroups.map((group) {
                final isExpanded = _expandedKey == group.groupKey;
                final planCount = group.entries.length;
                final singleEntry =
                    planCount == 1 ? group.entries.first : null;
                final singlePp = singleEntry?.paymentPlan;
                final singleInstCount = singlePp != null
                    ? (singlePp.installments.isNotEmpty
                        ? singlePp.installments.length
                        : singlePp.installmentCount)
                    : 0;

                final String groupBadgeLabel;
                final Color groupBadgeColor;
                if (group.isCompleted) {
                  groupBadgeLabel = planCount == 1
                      ? 'Tamamlandı'
                      : '$planCount Plan Tamamlandı';
                  groupBadgeColor = const Color(0xFF22C55E);
                } else if (group.hasNeedsPlan) {
                  groupBadgeLabel = group.needsPlanCount == planCount
                      ? 'Ödeme planı oluşturulmadı'
                      : '${group.needsPlanCount} plan oluşturulmadı · $planCount açık tedavi';
                  groupBadgeColor = const Color(0xFFF59E0B);
                } else if (planCount == 1) {
                  groupBadgeLabel = singleInstCount <= 1
                      ? 'Peşin Ödeme'
                      : '$singleInstCount Eşit Taksit';
                  groupBadgeColor = AppTheme.skyAccent;
                } else {
                  groupBadgeLabel = '$planCount Açık Tedavi Planı';
                  groupBadgeColor = AppTheme.skyAccent;
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.surfaceSlate : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isExpanded
                          ? AppTheme.skyAccent.withValues(alpha: 0.65)
                          : (isDark
                              ? AppTheme.skyLight.withValues(alpha: 0.22)
                              : const Color(0xFFCBD5E1)),
                      width: isExpanded ? 1.4 : 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InkWell(
                          onTap: () => setState(() {
                            _expandedKey =
                                isExpanded ? null : group.groupKey;
                          }),
                          child: Padding(
                            padding: const EdgeInsets.all(13),
                            child: Row(
                              children: [
                                Container(
                                  width: 102,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: group.isCompleted
                                        ? null
                                        : const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              AppTheme.cobaltBlue,
                                              AppTheme.iceBlue,
                                            ],
                                          ),
                                    color: group.isCompleted
                                        ? const Color(0xFF22C55E)
                                            .withValues(alpha: 0.18)
                                        : null,
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        group.isCompleted ? 'Ödendi' : 'Kalan',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: group.isCompleted
                                              ? const Color(0xFF4ADE80)
                                              : const Color(0xFFE0F2FE),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        AppFormatters.currency(
                                          group.isCompleted
                                              ? group.totalAmount
                                              : group.remaining,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                          color: group.isCompleted
                                              ? (isDark
                                                  ? Colors.white
                                                  : const Color(0xFF166534))
                                              : Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        group.patientName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '$planCount tedavi planı · Toplam ${AppFormatters.currency(group.totalAmount)} · Ödenen ${AppFormatters.currency(group.paidAmount)}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      StatusBadge(
                                        label: groupBadgeLabel,
                                        color: groupBadgeColor,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  isExpanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: AppTheme.mutedSlate,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (isExpanded)
                          Container(
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                            decoration: BoxDecoration(
                              color: AppTheme.iceBlue
                                  .withValues(alpha: isDark ? 0.06 : 0.04),
                              border: Border(
                                top: BorderSide(
                                  color:
                                      AppTheme.skyLight.withValues(alpha: 0.16),
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: group.entries.map((entry) {
                                final pp = entry.paymentPlan;
                                final instCount = pp != null
                                    ? (pp.installments.isNotEmpty
                                        ? pp.installments.length
                                        : pp.installmentCount)
                                    : 0;
                                final entryBadgeLabel = entry.isCompleted
                                    ? 'Tamamlandı'
                                    : entry.needsPlan
                                        ? 'Ödeme planı oluşturulmadı'
                                        : (instCount <= 1
                                            ? 'Peşin Ödeme'
                                            : '$instCount Eşit Taksit');
                                final entryBadgeColor = entry.isCompleted
                                    ? const Color(0xFF22C55E)
                                    : entry.needsPlan
                                        ? const Color(0xFFF59E0B)
                                        : AppTheme.skyAccent;

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF0E182D)
                                        : const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isDark
                                          ? AppTheme.skyLight
                                              .withValues(alpha: 0.18)
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  entry.title,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: isDark
                                                        ? Colors.white
                                                        : AppTheme.midnightNavy,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Toplam ${AppFormatters.currency(entry.totalAmount)} · Ödenen ${AppFormatters.currency(entry.paidAmount)}${entry.isCompleted ? '' : ' · Kalan ${AppFormatters.currency(entry.remaining)}'}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppTheme.mutedSlate,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          StatusBadge(
                                            label: entryBadgeLabel,
                                            color: entryBadgeColor,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      if (entry.needsPlan)
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: FilledButton.icon(
                                            onPressed: () =>
                                                _openCreatePlanDialog(entry),
                                            icon: const Icon(
                                              Icons.add_card_rounded,
                                              size: 18,
                                            ),
                                            label: const Text(
                                              'Ödeme Planı Oluştur',
                                            ),
                                            style: FilledButton.styleFrom(
                                              minimumSize: const Size(190, 42),
                                              textStyle: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        )
                                      else
                                        Column(
                                          children: pp!.installments.map((inst) {
                                            final isPaid = inst.status ==
                                                InstallmentStatus.paid;
                                            final single =
                                                pp.installments.length <= 1;
                                            return Container(
                                              margin: const EdgeInsets.only(
                                                bottom: 7,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 10,
                                              ),
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? const Color(0xFF13223F)
                                                    : Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(11),
                                                border: Border.all(
                                                  color: isDark
                                                      ? AppTheme.skyLight
                                                          .withValues(
                                                            alpha: 0.14,
                                                          )
                                                      : const Color(0xFFE2E8F0),
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          single
                                                              ? 'Peşin Ödeme'
                                                              : '${inst.installmentNumber}. Taksit',
                                                          style: TextStyle(
                                                            fontSize: 13,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: isDark
                                                                ? Colors.white
                                                                : AppTheme
                                                                    .midnightNavy,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 2,
                                                        ),
                                                        Text(
                                                          '${DateFormat('d MMM yyyy', 'tr_TR').format(inst.dueDate)} · ${AppFormatters.currency(inst.amount)}',
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 11.5,
                                                            color: AppTheme
                                                                .mutedSlate,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  if (isPaid)
                                                    StatusBadge(
                                                      label:
                                                          inst.paymentMethod !=
                                                                  null
                                                              ? '✓ Ödendi (${inst.paymentMethod!.label})'
                                                              : '✓ Ödendi',
                                                      color: const Color(
                                                        0xFF22C55E,
                                                      ),
                                                    )
                                                  else
                                                    InkWell(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        9,
                                                      ),
                                                      onTap: () =>
                                                          _openCollectDialog(
                                                        entry: entry,
                                                        inst: inst,
                                                        isSinglePayment: single,
                                                      ),
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 12,
                                                          vertical: 7,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: const Color(
                                                            0xFF22C55E,
                                                          ).withValues(
                                                            alpha: 0.16,
                                                          ),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(9),
                                                          border: Border.all(
                                                            color: const Color(
                                                              0xFF22C55E,
                                                            ).withValues(
                                                              alpha: 0.5,
                                                            ),
                                                          ),
                                                        ),
                                                        child: const Text(
                                                          'Tahsil Et',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: Color(
                                                              0xFF4ADE80,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
