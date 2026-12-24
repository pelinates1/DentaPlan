import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/denta_app_bar.dart';
import '../../widgets/status_badge.dart';

enum _AppointmentsViewMode { allPast, today, allFuture, singleDay }

/// S07 (Dentist) — Takvimli ve Saat Bazlı Randevular (Önceki / Bugün / İleri Tarih + Not)
class DentistAppointmentsScreen extends ConsumerStatefulWidget {
  const DentistAppointmentsScreen({super.key});

  @override
  ConsumerState<DentistAppointmentsScreen> createState() =>
      _DentistAppointmentsScreenState();
}

class _DentistAppointmentsScreenState
    extends ConsumerState<DentistAppointmentsScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  _AppointmentsViewMode _viewMode = _AppointmentsViewMode.today;
  String? _alertMessage;
  bool _alertIsSuccess = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _focusedMonth = DateTime(now.year, now.month, 1);
  }

  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Business Rule: A completed appointment's care note can only be edited if
  /// the patient has NOT had a newer completed appointment after it.
  bool _canEditCompletedCareNote(
    Appointment appt,
    List<Appointment> allAppts,
  ) {
    if (appt.status != AppointmentStatus.completed) return false;
    final hasNewerCompleted = allAppts.any((other) =>
        other.id != appt.id &&
        other.patientId == appt.patientId &&
        other.status == AppointmentStatus.completed &&
        other.scheduledAt.isAfter(appt.scheduledAt));
    return !hasNewerCompleted;
  }

  /// Business Rule: Future appointments (after today) are never confirmed before their day.
  (String, Color) _displayStatusForAppointment(Appointment appt, DateTime today) {
    final apptDay = _dayOnly(appt.scheduledAt.toLocal());
    if (apptDay.isAfter(today)) {
      if (appt.status == AppointmentStatus.cancelled) {
        return (AppointmentStatus.cancelled.label, AppointmentStatus.cancelled.color);
      }
      return (AppointmentStatus.requested.label, AppointmentStatus.requested.color);
    }
    if (apptDay.isBefore(today)) {
      if (appt.status == AppointmentStatus.requested ||
          appt.status == AppointmentStatus.confirmed) {
        return ('Süresi Geçti', const Color(0xFF64748B));
      }
    }
    return (appt.status.label, appt.status.color);
  }

  void _selectDate(DateTime date) {
    final d = _dayOnly(date);
    setState(() {
      _selectedDate = d;
      _focusedMonth = DateTime(d.year, d.month, 1);
      _viewMode = _AppointmentsViewMode.singleDay;
    });
  }

  Future<void> _openNoteDialog({
    required Appointment appt,
    required bool isFuturePrepNote,
    required String existingClinical,
    required String existingCare,
  }) async {
    final noteCtrl = TextEditingController(
      text: isFuturePrepNote ? existingClinical : existingCare,
    );
    final clinicalCtrl = TextEditingController(text: existingClinical);
    bool saving = false;

    final isCompleting =
        !isFuturePrepNote && appt.status == AppointmentStatus.confirmed;
    List<TreatmentItem> pendingItems = const [];
    final selectedItemIds = <String>{};
    if (isCompleting) {
      List<TreatmentPlan> allPlans =
          ref.read(treatmentPlansProvider).valueOrNull ??
              const <TreatmentPlan>[];
      if (allPlans.isEmpty) {
        try {
          allPlans = await ref.read(treatmentPlansProvider.future);
        } catch (_) {}
      }
      if (!mounted) {
        noteCtrl.dispose();
        clinicalCtrl.dispose();
        return;
      }
      pendingItems = allPlans
          .where((p) =>
              p.patientId == appt.patientId &&
              p.status != TreatmentPlanStatus.cancelled &&
              p.status != TreatmentPlanStatus.completed)
          .expand((p) => p.items)
          .where((i) => i.status != TreatmentItemStatus.completed)
          .toList();
      if (pendingItems.isNotEmpty) {
        final matchingPlanItem = appt.treatmentPlanId != null
            ? pendingItems
                .where((i) => i.planId == appt.treatmentPlanId)
                .toList()
            : const <TreatmentItem>[];
        selectedItemIds.add(
          matchingPlanItem.isNotEmpty
              ? matchingPlanItem.first.id
              : pendingItems.first.id,
        );
      }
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
                        isFuturePrepNote
                            ? '${appt.patientName} — İleri Tarih Notu'
                            : '${appt.patientName} — Seans & Bakım Notu',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (isCompleting && pendingItems.isNotEmpty) ...[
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
                      const SizedBox(height: 14),
                      if (!isFuturePrepNote) ...[
                        TextField(
                          controller: clinicalCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Klinik Seans Notu (opsiyonel)',
                            hintText: 'Örn: Kanal şekillendirme tamamlandı.',
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: noteCtrl,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: isFuturePrepNote
                              ? 'Hekim Hazırlık Notu'
                              : 'İşlem Sonrası Bakım Notu',
                          hintText: isFuturePrepNote
                              ? 'Örn: Panoramik röntgen ve ölçü kaşığı hazır olsun.'
                              : 'Örn: İlk 2 saat sıcak içecek tüketmeyin...',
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
                                      final repo = ref.read(
                                        appointmentRepositoryProvider,
                                      );
                                      if (isFuturePrepNote) {
                                        await repo.addSessionNote(
                                          appointmentId: appt.id,
                                          patientId: appt.patientId,
                                          clinicalSummary: noteCtrl.text.trim(),
                                          postCareInstructions: existingCare,
                                        );
                                      } else if (isCompleting) {
                                        await repo
                                            .completeAppointmentWithCareNote(
                                          appointmentId: appt.id,
                                          patientId: appt.patientId,
                                          clinicalSummary: clinicalCtrl.text,
                                          postCareInstructions: noteCtrl.text,
                                        );
                                        for (final itemId in selectedItemIds) {
                                          await ref
                                              .read(treatmentRepositoryProvider)
                                              .completeTreatmentItem(
                                                itemId: itemId,
                                              );
                                        }
                                        ref.invalidate(treatmentPlansProvider);
                                        ref.invalidate(
                                          toothChartProvider(appt.patientId),
                                        );
                                      } else {
                                        await repo.addSessionNote(
                                          appointmentId: appt.id,
                                          patientId: appt.patientId,
                                          clinicalSummary:
                                              clinicalCtrl.text.trim().isNotEmpty
                                                  ? clinicalCtrl.text.trim()
                                                  : 'Seans tamamlandı.',
                                          postCareInstructions: noteCtrl.text,
                                        );
                                      }
                                      ref.invalidate(appointmentsProvider);
                                      ref.invalidate(
                                        sessionNotesProvider(appt.id),
                                      );
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      if (mounted) {
                                        setState(() {
                                          _alertMessage = isFuturePrepNote
                                              ? 'Randevu notu kaydedildi.'
                                              : 'Seans ve bakım notu kaydedildi.';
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
                                : Text(
                                    isFuturePrepNote
                                        ? 'Kaydet'
                                        : (appt.status ==
                                                AppointmentStatus.confirmed
                                            ? 'Tamamla'
                                            : 'Güncelle'),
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
      },
    );

    noteCtrl.dispose();
    clinicalCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final appointmentsAsync = ref.watch(appointmentsProvider);
    final allAppts = (appointmentsAsync.valueOrNull ?? const <Appointment>[])
        .where((a) => user == null || a.dentistId == user.id)
        .toList();

    final today = _dayOnly(DateTime.now());
    final daysWithAppts = allAppts
        .where((a) => a.status != AppointmentStatus.cancelled)
        .map((a) => _dayOnly(a.scheduledAt.toLocal()))
        .toSet();

    final List<Appointment> shownAppts;
    final String listHeading;

    switch (_viewMode) {
      case _AppointmentsViewMode.allPast:
        shownAppts = allAppts
            .where((a) =>
                _dayOnly(a.scheduledAt.toLocal()).isBefore(today) ||
                a.status == AppointmentStatus.completed)
            .toList()
          ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
        listHeading = 'Önceki Randevular (${shownAppts.length})';
      case _AppointmentsViewMode.allFuture:
        shownAppts = allAppts
            .where((a) => _dayOnly(a.scheduledAt.toLocal()).isAfter(today))
            .toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
        listHeading = 'İleri Tarihli Randevular (${shownAppts.length})';
      case _AppointmentsViewMode.today:
        shownAppts = allAppts
            .where((a) => _isSameDay(a.scheduledAt.toLocal(), today))
            .toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
        listHeading =
            '${DateFormat('d MMMM yyyy', 'tr_TR').format(today)} (${shownAppts.length})';
      case _AppointmentsViewMode.singleDay:
        shownAppts = allAppts
            .where((a) => _isSameDay(a.scheduledAt.toLocal(), _selectedDate))
            .toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
        listHeading =
            '${DateFormat('d MMMM yyyy', 'tr_TR').format(_selectedDate)} (${shownAppts.length})';
    }

    final isWide = MediaQuery.sizeOf(context).width >= 880;
    final hPad = isWide ? 28.0 : 16.0;

    Widget buildCalendarCard() {
      final firstOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
      final daysInMonth =
          DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
      final leadingBlanks = firstOfMonth.weekday - 1; // Monday = 1 -> 0 blanks
      final totalCells = leadingBlanks + daysInMonth;

      return Container(
        padding: const EdgeInsets.all(16),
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
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Önceki ay',
                  onPressed: () => setState(() {
                    _focusedMonth = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month - 1,
                      1,
                    );
                  }),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  DateFormat('MMMM yyyy', 'tr_TR').format(_focusedMonth),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton(
                  tooltip: 'Sonraki ay',
                  onPressed: () => setState(() {
                    _focusedMonth = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month + 1,
                      1,
                    );
                  }),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Row(
              children: [
                _DowLabel('Pt'),
                _DowLabel('Sa'),
                _DowLabel('Ça'),
                _DowLabel('Pe'),
                _DowLabel('Cu'),
                _DowLabel('Ct'),
                _DowLabel('Pz'),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 4,
                childAspectRatio: 1.0,
              ),
              itemCount: totalCells,
              itemBuilder: (context, index) {
                if (index < leadingBlanks) return const SizedBox.shrink();
                final dayNum = index - leadingBlanks + 1;
                final cellDate = DateTime(
                  _focusedMonth.year,
                  _focusedMonth.month,
                  dayNum,
                );
                final isSelected =
                    (_viewMode == _AppointmentsViewMode.singleDay &&
                        _isSameDay(cellDate, _selectedDate)) ||
                    (_viewMode == _AppointmentsViewMode.today &&
                        _isSameDay(cellDate, today));
                final isTodayCell = _isSameDay(cellDate, today);
                final hasDot = daysWithAppts.contains(cellDate);
                final isPast = cellDate.isBefore(today);

                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _selectDate(cellDate),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
                            )
                          : null,
                      borderRadius: BorderRadius.circular(10),
                      border: isTodayCell && !isSelected
                          ? Border.all(color: AppTheme.skyAccent, width: 1.4)
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isSelected || isTodayCell
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : isTodayCell
                                    ? (isDark
                                        ? AppTheme.skyLight
                                        : const Color(0xFF0284C7))
                                    : isPast
                                        ? AppTheme.mutedSlate
                                        : (isDark
                                            ? Colors.white
                                            : AppTheme.midnightNavy),
                          ),
                        ),
                        if (hasDot) ...[
                          const SizedBox(height: 2),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color:
                                  isSelected ? Colors.white : AppTheme.skyAccent,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      );
    }

    Widget buildDayList() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_viewMode == _AppointmentsViewMode.singleDay) ...[
            Text(
              listHeading,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (shownAppts.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 38),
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
                  'Bu görünümde randevu bulunmuyor.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            ...shownAppts.map((appt) {
              final notes =
                  ref.watch(sessionNotesProvider(appt.id)).valueOrNull ??
                      const <SessionNote>[];
              final latestNote = notes.isNotEmpty ? notes.first : null;
              final clinicalNote = latestNote?.clinicalSummary.trim() ?? '';
              final careNote = latestNote?.postCareInstructions.trim() ?? '';

              final local = appt.scheduledAt.toLocal();
              final apptDay = _dayOnly(local);
              final isFuture = apptDay.isAfter(today);
              final isTodayAppt = _isSameDay(apptDay, today);
              final isPast =
                  apptDay.isBefore(today) ||
                  appt.status == AppointmentStatus.completed;

              final (statusLabel, statusColor) =
                  _displayStatusForAppointment(appt, today);
              final canEditCare = _canEditCompletedCareNote(appt, allAppts);
              final showFutureNoteBtn =
                  isFuture && appt.status != AppointmentStatus.cancelled;
              final showCompleteBtn =
                  isTodayAppt && appt.status == AppointmentStatus.confirmed;
              final showActionBtn =
                  showFutureNoteBtn || showCompleteBtn || canEditCare;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () =>
                      context.go('/treatments?patientId=${appt.patientId}'),
                  child: Container(
                    padding: const EdgeInsets.all(12),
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
                          width: 84,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            gradient: isPast
                                ? null
                                : const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppTheme.cobaltBlue,
                                      AppTheme.iceBlue,
                                    ],
                                  ),
                            color: isPast
                                ? AppTheme.mutedSlate.withValues(alpha: 0.18)
                                : null,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                DateFormat('HH:mm', 'tr_TR').format(local),
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: isPast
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
                                  color: isPast
                                      ? AppTheme.mutedSlate
                                      : const Color(0xFFE0F2FE),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      appt.patientName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge(
                                    label: statusLabel,
                                    color: statusColor,
                                  ),
                                ],
                              ),
                              if (appt.reason.trim().isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  appt.reason,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              if (clinicalNote.isNotEmpty && isFuture) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF59E0B)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFFF59E0B)
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Text(
                                    'Not: $clinicalNote',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? const Color(0xFFFDE68A)
                                          : const Color(0xFF92400E),
                                    ),
                                  ),
                                ),
                              ],
                              if (careNote.isNotEmpty && !isFuture) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        AppTheme.iceBlue.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppTheme.skyAccent
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Text(
                                    'Bakım Notu: $careNote',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? const Color(0xFFBAE6FD)
                                          : const Color(0xFF0C4A6E),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (showActionBtn) ...[
                          const SizedBox(width: 12),
                          showFutureNoteBtn
                              ? _ActionChipButton(
                                  label: clinicalNote.isNotEmpty
                                      ? '✎ Notu Düzenle'
                                      : '✎ Not Ekle',
                                  color: const Color(0xFFF59E0B),
                                  onTap: () => _openNoteDialog(
                                    appt: appt,
                                    isFuturePrepNote: true,
                                    existingClinical: clinicalNote,
                                    existingCare: careNote,
                                  ),
                                )
                              : showCompleteBtn
                                  ? _ActionChipButton(
                                      label: '✓ Tamamla & Bakım Notu',
                                      color: AppTheme.skyAccent,
                                      onTap: () => _openNoteDialog(
                                        appt: appt,
                                        isFuturePrepNote: false,
                                        existingClinical: clinicalNote,
                                        existingCare: careNote,
                                      ),
                                    )
                                  : _ActionChipButton(
                                      label: '✎ Bakım Notu',
                                      color: AppTheme.skyAccent,
                                      onTap: () => _openNoteDialog(
                                        appt: appt,
                                        isFuturePrepNote: false,
                                        existingClinical: clinicalNote,
                                        existingCare: careNote,
                                      ),
                                    ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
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
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Text(
                  'Randevular',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _QuickDatePill(
                      label: 'Önceki',
                      active: _viewMode == _AppointmentsViewMode.allPast,
                      isDark: isDark,
                      onTap: () => setState(
                        () => _viewMode = _AppointmentsViewMode.allPast,
                      ),
                    ),
                    _QuickDatePill(
                      label: 'Bugün',
                      active: _viewMode == _AppointmentsViewMode.today,
                      isDark: isDark,
                      onTap: () => setState(() {
                        _viewMode = _AppointmentsViewMode.today;
                        _selectedDate = today;
                        _focusedMonth = DateTime(today.year, today.month, 1);
                      }),
                    ),
                    _QuickDatePill(
                      label: 'İleri Tarihli',
                      active: _viewMode == _AppointmentsViewMode.allFuture,
                      isDark: isDark,
                      onTap: () => setState(
                        () => _viewMode = _AppointmentsViewMode.allFuture,
                      ),
                    ),
                  ],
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

            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 330, child: buildCalendarCard()),
                  const SizedBox(width: 20),
                  Expanded(child: buildDayList()),
                ],
              )
            else ...[
              buildCalendarCard(),
              const SizedBox(height: 18),
              buildDayList(),
            ],
          ],
        ),
      ),
    );
  }
}

class _DowLabel extends StatelessWidget {
  const _DowLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.mutedSlate,
          ),
        ),
      ),
    );
  }
}

class _QuickDatePill extends StatelessWidget {
  const _QuickDatePill({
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
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? Colors.transparent
                : (isDark
                    ? AppTheme.skyLight.withValues(alpha: 0.22)
                    : const Color(0xFFCBD5E1)),
          ),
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

class _ActionChipButton extends StatelessWidget {
  const _ActionChipButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}
