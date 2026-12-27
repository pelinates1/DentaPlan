import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/denta_app_bar.dart';
import '../../widgets/odontogram_widget.dart';
import '../../widgets/status_badge.dart';

enum _WorkspaceTab { teeth, plans, book }

/// Unified 3-in-1 Dentist Clinical Workspace (/treatments?patientId=...)
/// 1) Editable 32-Tooth FDI Odontogram
/// 2) Treatment Plans (Create New Plan + Mark Steps Completed)
/// 3) Conflict-Free Follow-Up Appointment Booking for the Patient
class DentistTreatmentsScreen extends ConsumerStatefulWidget {
  const DentistTreatmentsScreen({super.key, this.initialPatientId});

  final String? initialPatientId;

  @override
  ConsumerState<DentistTreatmentsScreen> createState() =>
      _DentistTreatmentsScreenState();
}

class _DentistTreatmentsScreenState
    extends ConsumerState<DentistTreatmentsScreen> {
  static const List<String> _allSlots = [
    '09:00',
    '09:30',
    '10:00',
    '10:30',
    '11:00',
    '11:30',
    '13:00',
    '13:30',
    '14:00',
    '14:30',
    '15:00',
    '15:30',
    '16:00',
    '16:30',
    '17:00',
  ];

  String? _selectedPatientId;
  _WorkspaceTab _activeTab = _WorkspaceTab.teeth;
  String? _alertMessage;
  bool _alertIsSuccess = false;

  // Floating downward patient dropdown
  final OverlayPortalController _patientMenuCtrl = OverlayPortalController();
  final LayerLink _patientMenuLink = LayerLink();
  bool _patientMenuOpen = false;

  // Booking tab state
  late DateTime _bookDate;
  String? _pickedSlot;
  Set<String> _busySlots = const {};
  bool _loadingSlots = false;
  bool _booking = false;
  final TextEditingController _bookReasonCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedPatientId = widget.initialPatientId;
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _bookDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBusySlots());
  }

  @override
  void didUpdateWidget(covariant DentistTreatmentsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPatientId != null &&
        widget.initialPatientId != oldWidget.initialPatientId) {
      setState(() => _selectedPatientId = widget.initialPatientId);
    }
  }

  @override
  void dispose() {
    _bookReasonCtrl.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _loadBusySlots() async {
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;
    setState(() => _loadingSlots = true);
    final slots = await ref
        .read(appointmentRepositoryProvider)
        .fetchDoctorBusySlots(dentistId: user.id, day: _bookDate);
    if (!mounted) return;
    setState(() {
      _busySlots = slots;
      if (_pickedSlot != null && slots.contains(_pickedSlot)) {
        _pickedSlot = null;
      }
      _loadingSlots = false;
    });
  }

  Future<void> _openEditToothDialog({
    required String patientId,
    required int toothNumber,
    ToothRecord? existing,
  }) async {
    ToothStatus selectedStatus = existing?.status ?? ToothStatus.healthy;
    final noteCtrl = TextEditingController(text: existing?.notes ?? '');
    bool saving = false;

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
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Diş #$toothNumber — İşlem & Durum Seçimi',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ToothStatus.values.map((st) {
                          final picked = selectedStatus == st;
                          return InkWell(
                            borderRadius: BorderRadius.circular(11),
                            onTap: () =>
                                setDialogState(() => selectedStatus = st),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: picked
                                    ? AppTheme.iceBlue.withValues(alpha: 0.2)
                                    : (isDark
                                        ? const Color(0xFF101B32)
                                        : const Color(0xFFF8FAFC)),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: picked
                                      ? AppTheme.skyAccent
                                      : (isDark
                                          ? AppTheme.skyLight
                                              .withValues(alpha: 0.2)
                                          : const Color(0xFFCBD5E1)),
                                  width: picked ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: st.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    st.label,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? Colors.white
                                          : AppTheme.midnightNavy,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: noteCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Klinik Not (opsiyonel)',
                          hintText: 'Örn: İmplant vidası yerleştirildi.',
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
                                          .read(treatmentRepositoryProvider)
                                          .upsertToothRecord(
                                            patientId: patientId,
                                            toothNumber: toothNumber,
                                            status: selectedStatus,
                                            notes: noteCtrl.text,
                                          );
                                      ref.invalidate(
                                        toothChartProvider(patientId),
                                      );
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      if (mounted) {
                                        setState(() {
                                          _alertMessage =
                                              'Diş #$toothNumber "${selectedStatus.label}" olarak güncellendi.';
                                          _alertIsSuccess = true;
                                        });
                                      }
                                    } catch (e) {
                                      setDialogState(() => saving = false);
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      if (mounted) {
                                        setState(() {
                                          _alertMessage = e.toString();
                                          _alertIsSuccess = false;
                                        });
                                      }
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(110, 42),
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
                                : const Text('Kaydet'),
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

    Future<void>.delayed(const Duration(milliseconds: 300), noteCtrl.dispose);
  }

  Future<void> _completeStep(TreatmentItem item, String patientId) async {
    try {
      await ref
          .read(treatmentRepositoryProvider)
          .completeTreatmentItem(itemId: item.id);
      ref.invalidate(treatmentPlansProvider);
      ref.invalidate(toothChartProvider(patientId));
      if (mounted) {
        setState(() {
          _alertMessage =
              '"${item.procedureName}" tamamlandı olarak işaretlendi.';
          _alertIsSuccess = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _alertMessage = e.toString();
          _alertIsSuccess = false;
        });
      }
    }
  }

  Future<void> _openCreatePlanDialog({
    required UserProfile patient,
    required UserProfile dentist,
  }) async {
    final appts =
        ref.read(appointmentsProvider).valueOrNull ?? const <Appointment>[];
    final hasValidVisit = appts.any(
      (a) =>
          a.patientId == patient.id &&
          a.dentistId == dentist.id &&
          (a.status == AppointmentStatus.confirmed ||
              a.status == AppointmentStatus.completed),
    );
    if (!hasValidVisit) {
      setState(() {
        _alertMessage =
            'Yeni tedavi planı oluşturmak için ${patient.fullName} ile onaylanmış veya tamamlanmış bir randevunuz olmalıdır.';
        _alertIsSuccess = false;
      });
      return;
    }

    List<DentalProcedure> procedures =
        ref.read(proceduresProvider).valueOrNull ?? const <DentalProcedure>[];
    if (procedures.isEmpty) {
      try {
        procedures = await ref.read(proceduresProvider.future);
      } catch (_) {}
    }
    List<Clinic> clinics =
        ref.read(clinicsProvider).valueOrNull ?? const <Clinic>[];
    if (clinics.isEmpty) {
      try {
        clinics = await ref.read(clinicsProvider.future);
      } catch (_) {}
    }
    if (!mounted) return;

    final clinicId = dentist.clinicId ??
        (clinics.isNotEmpty ? clinics.first.id : '');

    final titleCtrl = TextEditingController();
    final summaryCtrl = TextEditingController();
    final draftItems = <Map<String, dynamic>>[];

    DentalProcedure? selectedProc =
        procedures.isNotEmpty ? procedures.first : null;
    final toothCtrl = TextEditingController();
    bool saving = false;
    String? dialogError;

    bool isValidFdiTooth(int t) =>
        (t >= 11 && t <= 18) ||
        (t >= 21 && t <= 28) ||
        (t >= 31 && t <= 38) ||
        (t >= 41 && t <= 48);

    bool requiresToothNumber(DentalProcedure proc) {
      final lower = proc.name.toLowerCase();
      const generalKeywords = [
        'muayene',
        'kontrol',
        'röntgen',
        'temizli',
        'detartraj',
        'beyazlatma',
        'bleaching',
        'polisaj',
        'ortodonti',
        'şeffaf plak',
        'tel tedavisi',
        'gece plağı',
        'flor',
        'küretaj',
      ];
      return !generalKeywords.any((k) => lower.contains(k));
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final totalDraftPrice = draftItems.fold<double>(
              0,
              (sum, it) => sum + ((it['unit_price'] as num?)?.toDouble() ?? 0),
            );
            return Dialog(
              backgroundColor: isDark ? AppTheme.surfaceSlate : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: AppTheme.skyAccent.withValues(alpha: 0.4),
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${patient.fullName} — Yeni Tedavi Planı',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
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
                      TextField(
                        controller: titleCtrl,
                        onChanged: (_) => setDialogState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Plan Başlığı (opsiyonel)',
                          hintText: 'Boş bırakılırsa işlem adı kullanılır',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: summaryCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Kısa Özet (opsiyonel)',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'İşlem Adımı Ekle',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppTheme.skyLight
                              : const Color(0xFF0284C7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (procedures.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF101B32)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.skyLight.withValues(alpha: 0.2),
                            ),
                          ),
                          child: const Text(
                            'Tarife listesinde aktif işlem bulunamadı.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.mutedSlate,
                            ),
                          ),
                        )
                      else ...[
                        DropdownButtonFormField<DentalProcedure>(
                          initialValue: selectedProc,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'İşlem (Klinik Tarifesi)',
                          ),
                          items: procedures
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(
                                    '${p.name} — ${AppFormatters.currency(p.defaultPrice)}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            setDialogState(() {
                              selectedProc = val;
                              dialogError = null;
                            });
                          },
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: toothCtrl,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: selectedProc != null &&
                                          requiresToothNumber(selectedProc!)
                                      ? 'Diş No (zorunlu)'
                                      : 'Diş No (opsiyonel)',
                                  hintText: 'Örn: 36',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            if (selectedProc != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.iceBlue
                                      .withValues(alpha: isDark ? 0.14 : 0.09),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppTheme.skyAccent
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  AppFormatters.currency(
                                    selectedProc!.defaultPrice,
                                  ),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? AppTheme.skyLight
                                        : const Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              tooltip: 'Adımı Ekle',
                              onPressed: selectedProc == null
                                  ? null
                                  : () {
                                      final rawTooth = toothCtrl.text.trim();
                                      final needsTooth =
                                          requiresToothNumber(selectedProc!);
                                      int? tooth;
                                      if (rawTooth.isEmpty) {
                                        if (needsTooth) {
                                          setDialogState(() {
                                            dialogError =
                                                '"${selectedProc!.name}" dişe özel bir işlemdir; lütfen geçerli bir FDI diş numarası girin (11–18, 21–28, 31–38 veya 41–48).';
                                          });
                                          return;
                                        }
                                      } else {
                                        tooth = int.tryParse(rawTooth);
                                        if (tooth == null ||
                                            !isValidFdiTooth(tooth)) {
                                          setDialogState(() {
                                            dialogError =
                                                'Geçerli bir FDI diş numarası girin (11–18, 21–28, 31–38 veya 41–48).';
                                          });
                                          return;
                                        }
                                      }
                                      setDialogState(() {
                                        dialogError = null;
                                        draftItems.add({
                                          'procedure_id': selectedProc!.id,
                                          'procedure_name': selectedProc!.name,
                                          'tooth_number': tooth,
                                          'unit_price':
                                              selectedProc!.defaultPrice,
                                          'dentist_note': '',
                                        });
                                        toothCtrl.clear();
                                      });
                                    },
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                      ],
                      if (draftItems.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ...draftItems.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final it = entry.value;
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(it['procedure_name'] as String),
                            subtitle: Text(
                              '${it['tooth_number'] != null ? 'Diş #${it['tooth_number']} · ' : ''}${AppFormatters.currency(it['unit_price'] as num)}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                              ),
                              onPressed: () =>
                                  setDialogState(() => draftItems.removeAt(idx)),
                            ),
                          );
                        }),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Toplam Tarife Tutarı',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              AppFormatters.currency(totalDraftPrice),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? AppTheme.skyLight
                                    : const Color(0xFF0284C7),
                              ),
                            ),
                          ],
                        ),
                      ],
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
                            onPressed: saving ||
                                    draftItems.isEmpty ||
                                    clinicId.isEmpty
                                ? null
                                : () async {
                                    setDialogState(() => saving = true);
                                    try {
                                      final resolvedTitle =
                                          titleCtrl.text.trim().isNotEmpty
                                              ? titleCtrl.text.trim()
                                              : draftItems
                                                  .map((e) =>
                                                      e['procedure_name']
                                                          as String)
                                                  .toSet()
                                                  .take(2)
                                                  .join(' & ');
                                      await ref
                                          .read(treatmentRepositoryProvider)
                                          .createTreatmentPlan(
                                            patientId: patient.id,
                                            clinicId: clinicId,
                                            title: resolvedTitle,
                                            summary: summaryCtrl.text.trim(),
                                            items: draftItems,
                                          );
                                      ref.invalidate(treatmentPlansProvider);
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      if (mounted) {
                                        setState(() {
                                          _alertMessage =
                                              'Yeni tedavi planı oluşturuldu.';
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
                              minimumSize: const Size(140, 42),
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
                                : const Text('Planı Kaydet'),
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
      titleCtrl.dispose();
      summaryCtrl.dispose();
      toothCtrl.dispose();
    });
  }

  Future<void> _submitDoctorBooking({
    required UserProfile patient,
    required UserProfile dentist,
  }) async {
    if (_pickedSlot == null || _booking) return;

    final clinics = ref.read(clinicsProvider).valueOrNull ?? const <Clinic>[];
    final clinicId = dentist.clinicId ??
        (clinics.isNotEmpty ? clinics.first.id : '');
    if (clinicId.isEmpty) {
      setState(() {
        _alertMessage = 'Klinik bilgisi bulunamadı.';
        _alertIsSuccess = false;
      });
      return;
    }

    final parts = _pickedSlot!.split(':');
    final scheduledAt = DateTime(
      _bookDate.year,
      _bookDate.month,
      _bookDate.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    // Client-side conflict checks before DB guard
    final existingAppts =
        ref.read(appointmentsProvider).valueOrNull ?? const <Appointment>[];
    final activeSameDay = existingAppts.where((a) =>
        a.status != AppointmentStatus.cancelled &&
        _isSameDay(a.scheduledAt.toLocal(), scheduledAt));

    final samePatientSameDay = activeSameDay.any(
      (a) => a.patientId == patient.id && a.dentistId == dentist.id,
    );
    if (samePatientSameDay) {
      setState(() {
        _alertMessage =
            'Bu hastanın seçilen tarihte sizinle zaten aktif bir randevusu bulunuyor.';
        _alertIsSuccess = false;
      });
      return;
    }

    final sameHourConflict = activeSameDay.any((a) {
      final t = a.scheduledAt.toLocal();
      return t.hour == scheduledAt.hour &&
          t.minute == scheduledAt.minute &&
          (a.dentistId == dentist.id || a.patientId == patient.id);
    });
    if (sameHourConflict || _busySlots.contains(_pickedSlot)) {
      setState(() {
        _alertMessage = 'Seçilen gün ve saat dolu. Lütfen başka bir saat seçin.';
        _alertIsSuccess = false;
      });
      return;
    }

    setState(() {
      _booking = true;
      _alertMessage = null;
    });
    try {
      await ref.read(appointmentRepositoryProvider).createAppointment(
            patientId: patient.id,
            dentistId: dentist.id,
            clinicId: clinicId,
            scheduledAt: scheduledAt,
            reason: _bookReasonCtrl.text.trim().isNotEmpty
                ? _bookReasonCtrl.text.trim()
                : 'Hekim kontrol randevusu',
          );
      ref.invalidate(appointmentsProvider);
      _bookReasonCtrl.clear();
      setState(() {
        _pickedSlot = null;
        _alertMessage =
            '${patient.fullName} için ${DateFormat('d MMMM HH:mm', 'tr_TR').format(scheduledAt)} randevusu oluşturuldu.';
        _alertIsSuccess = true;
      });
      await _loadBusySlots();
    } catch (e) {
      if (mounted) {
        setState(() {
          _alertMessage = e.toString();
          _alertIsSuccess = false;
        });
      }
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dentist = ref.watch(currentUserProvider).valueOrNull;
    final patientsAsync = ref.watch(patientsProvider);
    final appointmentsAsync = ref.watch(appointmentsProvider);
    final plansAsync = ref.watch(treatmentPlansProvider);
    ref.watch(proceduresProvider);
    ref.watch(clinicsProvider);
    final allPatients = patientsAsync.valueOrNull ?? const <UserProfile>[];
    final allAppointments =
        appointmentsAsync.valueOrNull ?? const <Appointment>[];
    final allPlans = plansAsync.valueOrNull ?? const <TreatmentPlan>[];

    // Dentist only sees patients who have an appointment (non-cancelled) or plan with them
    final myPatientIds = <String>{
      if (dentist != null) ...[
        for (final a in allAppointments)
          if (a.dentistId == dentist.id &&
              a.status != AppointmentStatus.cancelled)
            a.patientId,
        for (final tp in allPlans)
          if (tp.dentistId == dentist.id) tp.patientId,
      ],
    };
    final patients = allPatients
        .where((p) => myPatientIds.contains(p.id))
        .toList();

    UserProfile? selectedPatient;
    if (patients.isNotEmpty) {
      selectedPatient = patients.firstWhere(
        (p) => p.id == _selectedPatientId,
        orElse: () => patients.first,
      );
      if (_selectedPatientId != selectedPatient.id) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() => _selectedPatientId = selectedPatient!.id);
          }
        });
      }
    }

    final isWide = MediaQuery.sizeOf(context).width >= 820;
    final hPad = isWide ? 28.0 : 16.0;

    return Scaffold(
      appBar: const DentaAppBar(automaticallyImplyLeading: false),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(patientsProvider);
          ref.invalidate(appointmentsProvider);
          ref.invalidate(treatmentPlansProvider);
          if (selectedPatient != null) {
            ref.invalidate(toothChartProvider(selectedPatient.id));
            ref.invalidate(patientMedicalProfileProvider(selectedPatient.id));
          }
          await _loadBusySlots();
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 32),
          children: [
            Text(
              'Tedaviler',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),

            if (_alertMessage != null) ...[
              AuthAlertBanner(
                message: _alertMessage!,
                isSuccess: _alertIsSuccess,
                onDismissed: () => setState(() => _alertMessage = null),
              ),
              const SizedBox(height: 14),
            ],

            if ((patientsAsync.isLoading || appointmentsAsync.isLoading) &&
                patients.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.skyAccent),
                ),
              )
            else if (selectedPatient == null)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.surfaceSlate : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppTheme.skyLight.withValues(alpha: 0.22),
                  ),
                ),
                child: const Center(
                  child: Text(
                    'Size ait randevusu bulunan kayıtlı hasta henüz yok.',
                  ),
                ),
              )
            else ...[
              _buildPatientHeaderCard(
                context: context,
                isDark: isDark,
                patients: patients,
                selectedPatient: selectedPatient,
              ),
              const SizedBox(height: 16),

              // 3-in-1 Sub-Tabs
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SubTabButton(
                    label: 'Diş Şeması',
                    icon: Icons.grid_view_rounded,
                    active: _activeTab == _WorkspaceTab.teeth,
                    isDark: isDark,
                    onTap: () => setState(() => _activeTab = _WorkspaceTab.teeth),
                  ),
                  _SubTabButton(
                    label: 'Tedavi Planı',
                    icon: Icons.medical_services_outlined,
                    active: _activeTab == _WorkspaceTab.plans,
                    isDark: isDark,
                    onTap: () => setState(() => _activeTab = _WorkspaceTab.plans),
                  ),
                  _SubTabButton(
                    label: 'Yeni Randevu Ver',
                    icon: Icons.event_available_rounded,
                    active: _activeTab == _WorkspaceTab.book,
                    isDark: isDark,
                    onTap: () {
                      setState(() => _activeTab = _WorkspaceTab.book);
                      _loadBusySlots();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_activeTab == _WorkspaceTab.teeth)
                _buildTeethSection(selectedPatient, isDark)
              else if (_activeTab == _WorkspaceTab.plans && dentist != null)
                _buildPlansSection(selectedPatient, dentist, isDark)
              else if (_activeTab == _WorkspaceTab.book && dentist != null)
                _buildBookingSection(selectedPatient, dentist, isDark),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPatientHeaderCard({
    required BuildContext context,
    required bool isDark,
    required List<UserProfile> patients,
    required UserProfile selectedPatient,
  }) {
    final theme = Theme.of(context);
    final med = ref
        .watch(patientMedicalProfileProvider(selectedPatient.id))
        .valueOrNull;

    final medParts = <String>[
      if (med != null && med.allergies.trim().isNotEmpty)
        'Alerji: ${med.allergies.trim()}',
      if (med != null && med.chronicConditions.trim().isNotEmpty)
        'Kronik: ${med.chronicConditions.trim()}',
      if (med != null && med.bloodType.trim().isNotEmpty) med.bloodType.trim(),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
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
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.skyAccent.withValues(alpha: 0.45),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 14,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hasta Dosyası',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isDark
                      ? const Color(0xFFBAE6FD)
                      : const Color(0xFF0369A1),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                selectedPatient.fullName,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (medParts.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    medParts.join(' · '),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFFFCA5A5)
                          : const Color(0xFFB91C1C),
                    ),
                  ),
                ),
              ],
            ],
          ),
          // Downward-opening floating patient selector
          CompositedTransformTarget(
            link: _patientMenuLink,
            child: OverlayPortal(
              controller: _patientMenuCtrl,
              overlayChildBuilder: (overlayCtx) {
                return Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () {
                          _patientMenuCtrl.hide();
                          setState(() => _patientMenuOpen = false);
                        },
                      ),
                    ),
                    CompositedTransformFollower(
                      link: _patientMenuLink,
                      showWhenUnlinked: false,
                      offset: const Offset(0, 50),
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          width: 240,
                          constraints: const BoxConstraints(maxHeight: 260),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF101B32)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppTheme.skyAccent.withValues(alpha: 0.5),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: ListView(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              shrinkWrap: true,
                              children: patients.map((p) {
                                final isCurrent = p.id == selectedPatient.id;
                                return InkWell(
                                  onTap: () {
                                    _patientMenuCtrl.hide();
                                    setState(() {
                                      _patientMenuOpen = false;
                                      _selectedPatientId = p.id;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    color: isCurrent
                                        ? AppTheme.iceBlue
                                            .withValues(alpha: 0.18)
                                        : Colors.transparent,
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            p.fullName,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: isCurrent
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: isCurrent
                                                  ? (isDark
                                                      ? AppTheme.skyLight
                                                      : const Color(0xFF0284C7))
                                                  : (isDark
                                                      ? Colors.white
                                                      : AppTheme.midnightNavy),
                                            ),
                                          ),
                                        ),
                                        if (isCurrent)
                                          Icon(
                                            Icons.check_rounded,
                                            size: 16,
                                            color: isDark
                                                ? AppTheme.skyLight
                                                : const Color(0xFF0284C7),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () {
                  if (_patientMenuOpen) {
                    _patientMenuCtrl.hide();
                    setState(() => _patientMenuOpen = false);
                  } else {
                    _patientMenuCtrl.show();
                    setState(() => _patientMenuOpen = true);
                  }
                },
                child: Container(
                  width: 240,
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF101B32) : Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _patientMenuOpen
                          ? AppTheme.skyAccent
                          : (isDark
                              ? AppTheme.skyLight.withValues(alpha: 0.32)
                              : const Color(0xFFCBD5E1)),
                      width: _patientMenuOpen ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selectedPatient.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white
                                : AppTheme.midnightNavy,
                          ),
                        ),
                      ),
                      Icon(
                        _patientMenuOpen
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: isDark
                            ? AppTheme.skyLight
                            : const Color(0xFF0284C7),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeethSection(UserProfile patient, bool isDark) {
    final chartAsync = ref.watch(toothChartProvider(patient.id));
    final records = chartAsync.valueOrNull ?? const <int, ToothRecord>{};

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (chartAsync.isLoading && records.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.skyAccent),
              ),
            )
          else
            OdontogramWidget(
              records: records,
              onToothTap: (toothNum) => _openEditToothDialog(
                patientId: patient.id,
                toothNumber: toothNum,
                existing: records[toothNum],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlansSection(
    UserProfile patient,
    UserProfile dentist,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    final plans = (ref.watch(treatmentPlansProvider).valueOrNull ??
            const <TreatmentPlan>[])
        .where((p) => p.patientId == patient.id)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: () => _openCreatePlanDialog(
              patient: patient,
              dentist: dentist,
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Yeni Tedavi Planı'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(170, 42),
              textStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (plans.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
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
                '${patient.fullName} için kayıtlı tedavi planı bulunmuyor.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          ...plans.map((plan) {
            final pct = (plan.progress * 100).round();
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plan.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${plan.completedItemsCount}/${plan.totalItemsCount} adım tamamlandı (%$pct)',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        label: plan.status.label,
                        color: plan.status.color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...plan.items.map((item) {
                    final isDone = item.status == TreatmentItemStatus.completed;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF101B32)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? AppTheme.skyLight.withValues(alpha: 0.16)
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
                                  item.procedureName,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white
                                        : AppTheme.midnightNavy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item.toothNumber != null ? 'Diş #${item.toothNumber} · ' : ''}${AppFormatters.currency(item.unitPrice)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.mutedSlate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (isDone)
                            const StatusBadge(
                              label: '✓ Tamamlandı',
                              color: Color(0xFF22C55E),
                            )
                          else
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const StatusBadge(
                                  label: 'Bekliyor',
                                  color: Color(0xFFF59E0B),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  borderRadius: BorderRadius.circular(9),
                                  onTap: () => _completeStep(item, patient.id),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          AppTheme.cobaltBlue,
                                          AppTheme.iceBlue,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: const Text(
                                      'Tamamla',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildBookingSection(
    UserProfile patient,
    UserProfile dentist,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final quickDays = List.generate(
      7,
      (i) => tomorrow.add(Duration(days: i)),
    );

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${patient.fullName} için İleri Tarih Randevusu',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: () async {
                  final picked = await _showDentaDatePicker(
                    context: context,
                    initialDate: _bookDate,
                    firstDate: tomorrow,
                    lastDate: tomorrow.add(const Duration(days: 90)),
                  );
                  if (picked != null) {
                    setState(() {
                      _bookDate =
                          DateTime(picked.year, picked.month, picked.day);
                      _pickedSlot = null;
                    });
                    await _loadBusySlots();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.iceBlue
                        .withValues(alpha: isDark ? 0.14 : 0.08),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: AppTheme.skyAccent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_month_rounded,
                        size: 16,
                        color: isDark
                            ? AppTheme.skyLight
                            : const Color(0xFF0284C7),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        DateFormat('d MMM yyyy', 'tr_TR').format(_bookDate),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppTheme.skyLight
                              : const Color(0xFF0284C7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 58,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: quickDays.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final d = quickDays[idx];
                final active = _isSameDay(d, _bookDate);
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    setState(() {
                      _bookDate = d;
                      _pickedSlot = null;
                    });
                    _loadBusySlots();
                  },
                  child: Container(
                    width: 68,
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
                          : (isDark
                              ? const Color(0xFF101B32)
                              : const Color(0xFFF8FAFC)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: active
                            ? Colors.transparent
                            : (isDark
                                ? AppTheme.skyLight.withValues(alpha: 0.2)
                                : const Color(0xFFCBD5E1)),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          DateFormat('EEE', 'tr_TR').format(d),
                          style: TextStyle(
                            fontSize: 11,
                            color: active
                                ? const Color(0xFFE0F2FE)
                                : AppTheme.mutedSlate,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          DateFormat('d MMM', 'tr_TR').format(d),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? Colors.white
                                : (isDark
                                    ? Colors.white
                                    : AppTheme.midnightNavy),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (_loadingSlots)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.skyAccent),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allSlots.map((slot) {
                final busy = _busySlots.contains(slot);
                final selected = _pickedSlot == slot;
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: busy
                      ? null
                      : () => setState(() => _pickedSlot = slot),
                  child: Container(
                    width: 82,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: selected
                          ? const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
                            )
                          : null,
                      color: selected
                          ? null
                          : (isDark
                              ? const Color(0xFF101B32)
                              : const Color(0xFFF8FAFC)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? Colors.transparent
                            : (isDark
                                ? AppTheme.skyLight.withValues(alpha: 0.2)
                                : const Color(0xFFCBD5E1)),
                      ),
                    ),
                    child: Text(
                      slot,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        decoration: busy ? TextDecoration.lineThrough : null,
                        color: busy
                            ? AppTheme.mutedSlate.withValues(alpha: 0.5)
                            : (selected
                                ? Colors.white
                                : (isDark
                                    ? Colors.white
                                    : AppTheme.midnightNavy)),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 14),
          TextField(
            controller: _bookReasonCtrl,
            decoration: const InputDecoration(
              labelText: 'Randevu Nedeni (opsiyonel)',
              hintText: 'Örn: Kanal 2. seans kontrol ve dolum',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _pickedSlot == null || _booking
                ? null
                : () => _submitDoctorBooking(
                      patient: patient,
                      dentist: dentist,
                    ),
            child: _booking
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.deepInk,
                    ),
                  )
                : const Text('Randevu Oluştur'),
          ),
        ],
      ),
    );
  }
}

class _SubTabButton extends StatelessWidget {
  const _SubTabButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active
                ? Colors.transparent
                : (isDark
                    ? AppTheme.skyLight.withValues(alpha: 0.22)
                    : const Color(0xFFCBD5E1)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: active
                  ? Colors.white
                  : (isDark ? AppTheme.skyLight : const Color(0xFF0284C7)),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: active
                    ? Colors.white
                    : (isDark ? AppTheme.mutedSlate : const Color(0xFF334155)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom Gece & Buz Mavi Turkish Calendar Picker Dialog
Future<DateTime?> _showDentaDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final minDay = DateTime(firstDate.year, firstDate.month, firstDate.day);
  final maxDay = DateTime(lastDate.year, lastDate.month, lastDate.day);
  DateTime selected = DateTime(
    initialDate.year,
    initialDate.month,
    initialDate.day,
  );
  DateTime focusedMonth = DateTime(selected.year, selected.month, 1);
  final todayNow = DateTime.now();
  final today = DateTime(todayNow.year, todayNow.month, todayNow.day);

  return showDialog<DateTime>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final isDark = theme.brightness == Brightness.dark;
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          final firstOfMonth =
              DateTime(focusedMonth.year, focusedMonth.month, 1);
          final daysInMonth =
              DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
          final leadingBlanks = firstOfMonth.weekday - 1;
          final totalCells = leadingBlanks + daysInMonth;

          final canPrevMonth = DateTime(
            focusedMonth.year,
            focusedMonth.month,
            0,
          ).isAfter(minDay.subtract(const Duration(days: 1)));
          final canNextMonth = DateTime(
            focusedMonth.year,
            focusedMonth.month + 1,
            1,
          ).isBefore(maxDay.add(const Duration(days: 1)));

          return Dialog(
            backgroundColor: isDark ? AppTheme.surfaceSlate : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(
                color: AppTheme.skyAccent.withValues(alpha: 0.45),
                width: 1.2,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(23),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Cobalt-to-Ice-Blue Header Banner
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tarih Seçin',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFE0F2FE),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('d MMMM yyyy, EEEE', 'tr_TR')
                                .format(selected),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Month Switcher + Calendar Grid
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                onPressed: canPrevMonth
                                    ? () => setDialogState(() {
                                          focusedMonth = DateTime(
                                            focusedMonth.year,
                                            focusedMonth.month - 1,
                                            1,
                                          );
                                        })
                                    : null,
                                icon: const Icon(Icons.chevron_left_rounded),
                              ),
                              Text(
                                DateFormat('MMMM yyyy', 'tr_TR')
                                    .format(focusedMonth),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              IconButton(
                                onPressed: canNextMonth
                                    ? () => setDialogState(() {
                                          focusedMonth = DateTime(
                                            focusedMonth.year,
                                            focusedMonth.month + 1,
                                            1,
                                          );
                                        })
                                    : null,
                                icon: const Icon(Icons.chevron_right_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Row(
                            children: [
                              _CalDow('Pt'),
                              _CalDow('Sa'),
                              _CalDow('Ça'),
                              _CalDow('Pe'),
                              _CalDow('Cu'),
                              _CalDow('Ct'),
                              _CalDow('Pz'),
                            ],
                          ),
                          const SizedBox(height: 8),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 4,
                              childAspectRatio: 1.05,
                            ),
                            itemCount: totalCells,
                            itemBuilder: (context, idx) {
                              if (idx < leadingBlanks) {
                                return const SizedBox.shrink();
                              }
                              final dNum = idx - leadingBlanks + 1;
                              final cellDate = DateTime(
                                focusedMonth.year,
                                focusedMonth.month,
                                dNum,
                              );
                              final disabled = cellDate.isBefore(minDay) ||
                                  cellDate.isAfter(maxDay);
                              final isPicked =
                                  cellDate.year == selected.year &&
                                      cellDate.month == selected.month &&
                                      cellDate.day == selected.day;
                              final isToday = cellDate.year == today.year &&
                                  cellDate.month == today.month &&
                                  cellDate.day == today.day;

                              return InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: disabled
                                    ? null
                                    : () => setDialogState(
                                        () => selected = cellDate,
                                      ),
                                child: Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    gradient: isPicked
                                        ? const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              AppTheme.cobaltBlue,
                                              AppTheme.iceBlue,
                                            ],
                                          )
                                        : null,
                                    borderRadius: BorderRadius.circular(10),
                                    border: isToday && !isPicked
                                        ? Border.all(
                                            color: AppTheme.skyAccent,
                                            width: 1.3,
                                          )
                                        : null,
                                    boxShadow: isPicked
                                        ? [
                                            BoxShadow(
                                              color: AppTheme.iceBlue
                                                  .withValues(alpha: 0.35),
                                              blurRadius: 8,
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Text(
                                    '$dNum',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isPicked || isToday
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: disabled
                                          ? AppTheme.mutedSlate
                                              .withValues(alpha: 0.35)
                                          : isPicked
                                              ? Colors.white
                                              : isToday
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
                            },
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(),
                                child: const Text('Vazgeç'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.of(ctx).pop(selected),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(110, 42),
                                ),
                                child: const Text('Tarihi Seç'),
                              ),
                            ],
                          ),
                        ],
                      ),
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

class _CalDow extends StatelessWidget {
  const _CalDow(this.text);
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
