import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/tooth_logo.dart';

/// S08 — Book Appointment Screen (Randevu Al)
/// Progressive Hastane -> Bölüm -> Doktor -> Gün -> Saat booking flow.
class BookAppointmentScreen extends ConsumerStatefulWidget {
  const BookAppointmentScreen({
    super.key,
    this.initialClinicId,
    this.initialDentistId,
  });

  final String? initialClinicId;
  final String? initialDentistId;

  @override
  ConsumerState<BookAppointmentScreen> createState() =>
      _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends ConsumerState<BookAppointmentScreen> {
  static const List<String> _timeSlots = [
    '09:00',
    '09:30',
    '10:00',
    '10:30',
    '11:00',
    '11:30',
    '13:30',
    '14:00',
    '14:30',
    '15:00',
    '15:30',
    '16:00',
  ];

  final _clinicCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();
  final _doctorCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  Clinic? _selectedClinic;
  String? _selectedDept;
  DentistProfile? _selectedDoctor;
  int? _selectedDayIndex;
  String? _selectedSlot;

  String? _openCombo; // 'clinic' | 'dept' | 'doctor' | null
  bool _saving = false;
  bool _prefilled = false;
  bool _loadingSlots = false;
  Set<String> _doctorBusySlots = const <String>{};

  String? _alertMessage;
  bool _alertIsSuccess = false;

  late final List<DateTime> _days = _buildUpcomingClinicDays();

  static List<DateTime> _buildUpcomingClinicDays() {
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    final result = <DateTime>[];
    while (result.length < 5) {
      if (cursor.weekday != DateTime.sunday) {
        result.add(cursor);
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  @override
  void dispose() {
    _clinicCtrl.dispose();
    _deptCtrl.dispose();
    _doctorCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _clearAlert() {
    if (_alertMessage != null) {
      _alertMessage = null;
      _alertIsSuccess = false;
    }
  }

  String _trLower(String value) {
    return value
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .replaceAll('Ğ', 'ğ')
        .replaceAll('Ü', 'ü')
        .replaceAll('Ş', 'ş')
        .replaceAll('Ö', 'ö')
        .replaceAll('Ç', 'ç')
        .toLowerCase();
  }

  void _tryPrefill(List<Clinic> clinics, List<DentistProfile> dentists) {
    if (_prefilled) return;
    if ((widget.initialClinicId ?? '').isEmpty &&
        (widget.initialDentistId ?? '').isEmpty) {
      _prefilled = true;
      return;
    }
    if (clinics.isEmpty && dentists.isEmpty) return;

    DentistProfile? matchedDoc;
    if ((widget.initialDentistId ?? '').isNotEmpty) {
      for (final d in dentists) {
        if (d.userId == widget.initialDentistId) {
          matchedDoc = d;
          break;
        }
      }
    }

    final targetClinicId = matchedDoc?.clinicId ?? widget.initialClinicId;
    Clinic? matchedClinic;
    if ((targetClinicId ?? '').isNotEmpty) {
      for (final c in clinics) {
        if (c.id == targetClinicId) {
          matchedClinic = c;
          break;
        }
      }
    }

    _prefilled = true;
    if (matchedClinic != null) {
      _selectedClinic = matchedClinic;
      _clinicCtrl.text = matchedClinic.name;
    }
    if (matchedDoc != null) {
      _selectedDept = matchedDoc.specialty;
      _deptCtrl.text = matchedDoc.specialty;
      _selectedDoctor = matchedDoc;
      _doctorCtrl.text = matchedDoc.fullName;
    }
  }

  List<String> _departmentsForClinic(
    Clinic? clinic,
    List<DentistProfile> dentists,
  ) {
    if (clinic == null) return const [];
    final set = <String>{};
    for (final d in dentists) {
      if (d.clinicId == clinic.id || d.clinicId == null) {
        if (d.specialty.trim().isNotEmpty) {
          set.add(d.specialty.trim());
        }
      }
    }
    final list = set.toList()..sort();
    return list;
  }

  List<DentistProfile> _doctorsForSelection(
    Clinic? clinic,
    String? dept,
    List<DentistProfile> dentists,
  ) {
    if (clinic == null || dept == null) return const [];
    return dentists
        .where(
          (d) =>
              (d.clinicId == clinic.id || d.clinicId == null) &&
              d.specialty.trim() == dept,
        )
        .toList();
  }

  bool _isActiveAppointment(Appointment a) {
    return a.status == AppointmentStatus.requested ||
        a.status == AppointmentStatus.confirmed;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Returns a conflict message if the patient already has an active
  /// appointment on [day] with the same doctor or the same department.
  String? _dayBlockReason({
    required DateTime day,
    required DentistProfile doctor,
    required String dept,
    required List<Appointment> existingAppointments,
    required List<DentistProfile> allDentists,
  }) {
    final specialtyByDentist = <String, String>{
      for (final d in allDentists) d.userId: d.specialty.trim(),
    };

    for (final a in existingAppointments) {
      if (!_isActiveAppointment(a)) continue;
      final local = a.scheduledAt.toLocal();
      if (!_isSameDay(local, day)) continue;

      if (a.dentistId == doctor.userId) {
        return 'Bu tarihte ${doctor.fullName} ile zaten aktif bir randevunuz bulunuyor. Farklı bir gün veya hekim seçebilirsiniz.';
      }

      final existingSpec = specialtyByDentist[a.dentistId];
      if (existingSpec != null &&
          existingSpec.isNotEmpty &&
          _trLower(existingSpec) == _trLower(dept)) {
        return 'Bu tarihte $dept bölümünden zaten aktif bir randevunuz bulunuyor. Farklı bir gün veya bölüm seçebilirsiniz.';
      }
    }
    return null;
  }

  Set<String> _unavailableSlotsFor(
    DateTime day,
    DentistProfile doctor,
    List<Appointment> existingAppointments,
  ) {
    final now = DateTime.now();
    final unavailable = <String>{..._doctorBusySlots};

    for (final slot in _timeSlots) {
      final parts = slot.split(':');
      final slotDt = DateTime(
        day.year,
        day.month,
        day.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      if (slotDt.isBefore(now)) {
        unavailable.add(slot);
      }
    }

    for (final a in existingAppointments) {
      if (!_isActiveAppointment(a)) continue;
      final local = a.scheduledAt.toLocal();
      if (!_isSameDay(local, day)) continue;

      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      unavailable.add('$hh:$mm');
    }

    return unavailable;
  }

  Future<void> _onSelectDay(int idx) async {
    final doctor = _selectedDoctor;
    final day = _days[idx];
    setState(() {
      _clearAlert();
      _openCombo = null;
      _selectedDayIndex = idx;
      _selectedSlot = null;
      _doctorBusySlots = const <String>{};
      _loadingSlots = doctor != null;
    });

    if (doctor == null) return;
    final busy = await ref
        .read(appointmentRepositoryProvider)
        .fetchDoctorBusySlots(dentistId: doctor.userId, day: day);
    if (!mounted) return;
    if (_selectedDayIndex == idx && _selectedDoctor?.userId == doctor.userId) {
      setState(() {
        _doctorBusySlots = busy;
        _loadingSlots = false;
      });
    }
  }

  void _selectClinic(Clinic clinic) {
    setState(() {
      _clearAlert();
      final changed = _selectedClinic?.id != clinic.id;
      _selectedClinic = clinic;
      _clinicCtrl.text = clinic.name;
      if (changed) {
        _selectedDept = null;
        _deptCtrl.clear();
        _selectedDoctor = null;
        _doctorCtrl.clear();
        _selectedDayIndex = null;
        _selectedSlot = null;
        _doctorBusySlots = const <String>{};
      }
      _openCombo = null;
    });
  }

  void _selectDept(String dept) {
    setState(() {
      _clearAlert();
      final changed = _selectedDept != dept;
      _selectedDept = dept;
      _deptCtrl.text = dept;
      if (changed) {
        _selectedDoctor = null;
        _doctorCtrl.clear();
        _selectedDayIndex = null;
        _selectedSlot = null;
        _doctorBusySlots = const <String>{};
      }
      _openCombo = null;
    });
  }

  void _selectDoctor(DentistProfile doctor) {
    setState(() {
      _clearAlert();
      final changed = _selectedDoctor?.userId != doctor.userId;
      _selectedDoctor = doctor;
      _doctorCtrl.text = doctor.fullName;
      if (changed) {
        _selectedDayIndex = null;
        _selectedSlot = null;
        _doctorBusySlots = const <String>{};
      }
      _openCombo = null;
    });
  }

  Future<void> _confirmBooking() async {
    final user = ref.read(currentUserProvider).valueOrNull;
    final clinic = _selectedClinic;
    final doctor = _selectedDoctor;
    final day = _selectedDayIndex != null ? _days[_selectedDayIndex!] : null;
    final slot = _selectedSlot;

    if (user == null ||
        clinic == null ||
        doctor == null ||
        day == null ||
        slot == null) {
      return;
    }

    final parts = slot.split(':');
    final scheduledAt = DateTime(
      day.year,
      day.month,
      day.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    if (scheduledAt.isBefore(DateTime.now())) {
      setState(() {
        _alertIsSuccess = false;
        _alertMessage = 'Geçmiş bir saat için randevu oluşturulamaz.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _clearAlert();
      _openCombo = null;
    });

    try {
      // Fresh server-side conflict verification before insert
      final repo = ref.read(appointmentRepositoryProvider);
      final freshAppts = await repo.fetchAppointments();
      final allDentists =
          ref.read(dentistsProvider).valueOrNull ?? const <DentistProfile>[];
      final dayConflict = _dayBlockReason(
        day: day,
        doctor: doctor,
        dept: _selectedDept ?? doctor.specialty,
        existingAppointments: freshAppts,
        allDentists: allDentists,
      );
      if (dayConflict != null) {
        if (mounted) {
          setState(() {
            _alertIsSuccess = false;
            _alertMessage = dayConflict;
          });
        }
        return;
      }

      final freshDoctorBusy = await repo.fetchDoctorBusySlots(
        dentistId: doctor.userId,
        day: day,
      );
      if (freshDoctorBusy.contains(slot)) {
        if (mounted) {
          setState(() {
            _doctorBusySlots = freshDoctorBusy;
            _selectedSlot = null;
            _alertIsSuccess = false;
            _alertMessage =
                '${doctor.fullName} için Saat $slot az önce doldu. Lütfen başka bir saat seçin.';
          });
        }
        return;
      }

      final patientSameTime = freshAppts.any((a) {
        if (!_isActiveAppointment(a)) return false;
        final local = a.scheduledAt.toLocal();
        return _isSameDay(local, day) &&
            local.hour == scheduledAt.hour &&
            local.minute == scheduledAt.minute;
      });
      if (patientSameTime) {
        if (mounted) {
          setState(() {
            _selectedSlot = null;
            _alertIsSuccess = false;
            _alertMessage =
                'Saat $slot için zaten başka bir aktif randevunuz bulunuyor.';
          });
        }
        return;
      }

      await repo.createAppointment(
        patientId: user.id,
        dentistId: doctor.userId,
        clinicId: clinic.id,
        scheduledAt: scheduledAt,
        reason: _noteCtrl.text.trim(),
      );
      ref.invalidate(appointmentsProvider);

      final dateLabel = DateFormat('d MMMM yyyy', 'tr_TR').format(day);
      if (!mounted) return;
      setState(() {
        _selectedClinic = null;
        _selectedDept = null;
        _selectedDoctor = null;
        _selectedDayIndex = null;
        _selectedSlot = null;
        _doctorBusySlots = const <String>{};
        _clinicCtrl.clear();
        _deptCtrl.clear();
        _doctorCtrl.clear();
        _noteCtrl.clear();
        _alertIsSuccess = true;
        _alertMessage =
            'Randevu talebiniz oluşturuldu: ${doctor.fullName} — $dateLabel, Saat $slot';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _alertIsSuccess = false;
        _alertMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clinicsAsync = ref.watch(clinicsProvider);
    final dentistsAsync = ref.watch(dentistsProvider);
    final apptsAsync = ref.watch(appointmentsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    final clinics = clinicsAsync.valueOrNull ?? const <Clinic>[];
    final dentists = dentistsAsync.valueOrNull ?? const <DentistProfile>[];
    final existingAppts = apptsAsync.valueOrNull ?? const <Appointment>[];

    _tryPrefill(clinics, dentists);

    final departments = _departmentsForClinic(_selectedClinic, dentists);
    final doctors =
        _doctorsForSelection(_selectedClinic, _selectedDept, dentists);

    final allThreeChosen = _selectedClinic != null &&
        _selectedDept != null &&
        _selectedDoctor != null;
    final selectedDay =
        (allThreeChosen && _selectedDayIndex != null)
            ? _days[_selectedDayIndex!]
            : null;
    final canConfirm =
        allThreeChosen && selectedDay != null && _selectedSlot != null;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 860;
    final hPad = isWide ? 28.0 : 16.0;

    final card1 = _buildSelectionCard(
      isDark: isDark,
      clinics: clinics,
      departments: departments,
      doctors: doctors,
      isLoading: clinicsAsync.isLoading || dentistsAsync.isLoading,
    );

    final card2 = allThreeChosen
        ? _buildDateTimeCard(
            isDark: isDark,
            selectedDay: selectedDay,
            canConfirm: canConfirm,
            existingAppts: existingAppts,
            allDentists: dentists,
          )
        : null;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        if (_openCombo != null) {
          setState(() => _openCombo = null);
        }
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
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
                                  color: AppTheme.skyAccent
                                      .withValues(alpha: 0.8),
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
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(hPad, 22, hPad, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Randevu Al',
                style: TextStyle(
                  fontSize: isWide ? 24 : 21,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppTheme.midnightNavy,
                  letterSpacing: -0.3,
                ),
              ),
              if (_alertMessage != null) ...[
                const SizedBox(height: 14),
                AuthAlertBanner(
                  message: _alertMessage!,
                  isSuccess: _alertIsSuccess,
                ),
              ],
              const SizedBox(height: 18),
              if (isWide && card2 != null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: card1),
                    const SizedBox(width: 20),
                    Expanded(child: card2),
                  ],
                )
              else ...[
                card1,
                if (card2 != null) ...[
                  const SizedBox(height: 18),
                  card2,
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionCard({
    required bool isDark,
    required List<Clinic> clinics,
    required List<String> departments,
    required List<DentistProfile> doctors,
    required bool isLoading,
  }) {
    final clinicNames = clinics.map((c) => c.name).toList();
    final doctorNames = doctors.map((d) => d.fullName).toList();

    return _panelContainer(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Hastane, Bölüm ve Hekim',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppTheme.midnightNavy,
                  ),
                ),
              ),
              if (isLoading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 18),

          // Hastane / Klinik
          _SearchableComboField(
            label: 'Hastane / Klinik',
            hint: 'Hastane seçiniz veya yazınız...',
            controller: _clinicCtrl,
            options: clinicNames,
            selectedValue: _selectedClinic?.name,
            isOpen: _openCombo == 'clinic',
            enabled: true,
            isDark: isDark,
            emptyText: 'Aktif hastane bulunamadı',
            trLower: _trLower,
            onToggle: () => setState(() {
              _clearAlert();
              _openCombo = _openCombo == 'clinic' ? null : 'clinic';
            }),
            onFocusOpen: () => setState(() {
              _clearAlert();
              _openCombo = 'clinic';
            }),
            onChanged: (val) {
              setState(() {
                _clearAlert();
                _openCombo = 'clinic';
                Clinic? exact;
                for (final c in clinics) {
                  if (_trLower(c.name) == _trLower(val.trim())) {
                    exact = c;
                    break;
                  }
                }
                if (_selectedClinic?.id != exact?.id) {
                  _selectedClinic = exact;
                  _selectedDept = null;
                  _deptCtrl.clear();
                  _selectedDoctor = null;
                  _doctorCtrl.clear();
                  _selectedDayIndex = null;
                  _selectedSlot = null;
                }
              });
            },
            onSelected: (name) {
              final clinic = clinics.firstWhere((c) => c.name == name);
              _selectClinic(clinic);
            },
          ),
          const SizedBox(height: 16),

          // Bölüm
          _SearchableComboField(
            label: 'Bölüm',
            hint: _selectedClinic != null
                ? 'Bölüm seçiniz veya yazınız...'
                : 'Önce hastane seçiniz...',
            controller: _deptCtrl,
            options: departments,
            selectedValue: _selectedDept,
            isOpen: _openCombo == 'dept',
            enabled: _selectedClinic != null,
            isDark: isDark,
            emptyText: 'Bu klinikte aktif bölüm bulunamadı',
            trLower: _trLower,
            onToggle: () => setState(() {
              _clearAlert();
              _openCombo = _openCombo == 'dept' ? null : 'dept';
            }),
            onFocusOpen: () => setState(() {
              _clearAlert();
              _openCombo = 'dept';
            }),
            onChanged: (val) {
              setState(() {
                _clearAlert();
                _openCombo = 'dept';
                String? exact;
                for (final dp in departments) {
                  if (_trLower(dp) == _trLower(val.trim())) {
                    exact = dp;
                    break;
                  }
                }
                if (_selectedDept != exact) {
                  _selectedDept = exact;
                  _selectedDoctor = null;
                  _doctorCtrl.clear();
                  _selectedDayIndex = null;
                  _selectedSlot = null;
                }
              });
            },
            onSelected: _selectDept,
          ),
          const SizedBox(height: 16),

          // Doktor (NO stars/ratings)
          _SearchableComboField(
            label: 'Doktor',
            hint: (_selectedClinic != null && _selectedDept != null)
                ? 'Doktor seçiniz veya yazınız...'
                : 'Önce hastane ve bölüm seçiniz...',
            controller: _doctorCtrl,
            options: doctorNames,
            selectedValue: _selectedDoctor?.fullName,
            isOpen: _openCombo == 'doctor',
            enabled: _selectedClinic != null && _selectedDept != null,
            isDark: isDark,
            emptyText: 'Bu bölümde aktif doktor bulunamadı',
            trLower: _trLower,
            onToggle: () => setState(() {
              _clearAlert();
              _openCombo = _openCombo == 'doctor' ? null : 'doctor';
            }),
            onFocusOpen: () => setState(() {
              _clearAlert();
              _openCombo = 'doctor';
            }),
            onChanged: (val) {
              setState(() {
                _clearAlert();
                _openCombo = 'doctor';
                DentistProfile? exact;
                for (final d in doctors) {
                  if (_trLower(d.fullName) == _trLower(val.trim())) {
                    exact = d;
                    break;
                  }
                }
                if (_selectedDoctor?.userId != exact?.userId) {
                  _selectedDoctor = exact;
                  _selectedDayIndex = null;
                  _selectedSlot = null;
                }
              });
            },
            onSelected: (name) {
              final doc = doctors.firstWhere((d) => d.fullName == name);
              _selectDoctor(doc);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDateTimeCard({
    required bool isDark,
    required DateTime? selectedDay,
    required bool canConfirm,
    required List<Appointment> existingAppts,
    required List<DentistProfile> allDentists,
  }) {
    final dayBlockReason = (selectedDay != null &&
            _selectedDoctor != null &&
            _selectedDept != null)
        ? _dayBlockReason(
            day: selectedDay,
            doctor: _selectedDoctor!,
            dept: _selectedDept!,
            existingAppointments: existingAppts,
            allDentists: allDentists,
          )
        : null;

    final unavailable = (selectedDay != null && _selectedDoctor != null)
        ? _unavailableSlotsFor(selectedDay, _selectedDoctor!, existingAppts)
        : const <String>{};

    final effectiveCanConfirm = canConfirm && dayBlockReason == null;

    return _panelContainer(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Gün ve Saat Seçimi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : AppTheme.midnightNavy,
            ),
          ),
          const SizedBox(height: 16),

          // 5-Day Horizontal Strip
          Row(
            children: List.generate(_days.length, (idx) {
              final d = _days[idx];
              final isSelected = _selectedDayIndex == idx;
              final dayShort = DateFormat('EEE', 'tr_TR').format(d);
              final dayNum = DateFormat('d', 'tr_TR').format(d);
              final monthShort = DateFormat('MMM', 'tr_TR').format(d);

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: idx < _days.length - 1 ? 8 : 0,
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _onSelectDay(idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        vertical: 11,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppTheme.cobaltBlue,
                                  AppTheme.iceBlue,
                                ],
                              )
                            : null,
                        color: isSelected
                            ? null
                            : (isDark
                                ? const Color(0xFF101B32)
                                : const Color(0xFFF8FAFC)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.skyLight.withValues(alpha: 0.7)
                              : (isDark
                                  ? AppTheme.skyLight.withValues(alpha: 0.22)
                                  : const Color(0xFFCBD5E1)),
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color:
                                      AppTheme.iceBlue.withValues(alpha: 0.28),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _capitalize(dayShort),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.88)
                                  : AppTheme.mutedSlate,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            dayNum,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark
                                      ? Colors.white
                                      : AppTheme.midnightNavy),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _capitalize(monthShort),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.88)
                                  : AppTheme.mutedSlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),

          // Same-day doctor/department conflict OR Time Slots Grid
          if (selectedDay != null && dayBlockReason != null) ...[
            const SizedBox(height: 18),
            AuthAlertBanner(
              message: dayBlockReason,
              isSuccess: false,
            ),
          ] else if (selectedDay != null) ...[
            const SizedBox(height: 18),
            if (_loadingSlots)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                ),
              )
            else
              LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 420 ? 4 : 3;
                const spacing = 8.0;
                final itemWidth =
                    (constraints.maxWidth - spacing * (cols - 1)) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: _timeSlots.map((slot) {
                    final isDisabled = unavailable.contains(slot);
                    final isSelected = _selectedSlot == slot && !isDisabled;

                    return SizedBox(
                      width: itemWidth,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: isDisabled
                            ? null
                            : () => setState(() {
                                  _clearAlert();
                                  _openCombo = null;
                                  _selectedSlot = slot;
                                }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppTheme.cobaltBlue,
                                      AppTheme.iceBlue,
                                    ],
                                  )
                                : null,
                            color: isSelected
                                ? null
                                : isDisabled
                                    ? (isDark
                                        ? const Color(0xFF0C1526)
                                        : const Color(0xFFF1F5F9))
                                    : (isDark
                                        ? const Color(0xFF101B32)
                                        : Colors.white),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.skyLight.withValues(alpha: 0.7)
                                  : isDisabled
                                      ? (isDark
                                          ? const Color(0xFF1E293B)
                                          : const Color(0xFFE2E8F0))
                                      : (isDark
                                          ? AppTheme.skyLight
                                              .withValues(alpha: 0.22)
                                          : const Color(0xFFCBD5E1)),
                            ),
                          ),
                          child: Text(
                            slot,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              decoration: isDisabled
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              color: isSelected
                                  ? Colors.white
                                  : isDisabled
                                      ? const Color(0xFF475569)
                                      : (isDark
                                          ? AppTheme.silverText
                                          : AppTheme.midnightNavy),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],

          // Optional Note + Summary + Confirm Button — only after day + slot selected
          if (effectiveCanConfirm) ...[
            const SizedBox(height: 18),
            TextField(
              controller: _noteCtrl,
              onChanged: (_) => setState(_clearAlert),
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white : AppTheme.midnightNavy,
              ),
              decoration: InputDecoration(
                hintText: 'Randevu sebebi / kısa not (opsiyonel)',
                fillColor: isDark ? const Color(0xFF101B32) : Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.iceBlue.withValues(alpha: isDark ? 0.12 : 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.skyAccent.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedClinic!.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppTheme.midnightNavy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$_selectedDept • ${_selectedDoctor!.fullName}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${DateFormat('d MMMM yyyy', 'tr_TR').format(selectedDay!)} • Saat $_selectedSlot',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color:
                          isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.skyLight.withValues(alpha: 0.5),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.iceBlue.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _saving ? null : _confirmBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Randevuyu Onayla',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _panelContainer({required bool isDark, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceSlate : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? AppTheme.skyLight.withValues(alpha: 0.22)
              : const Color(0xFFCBD5E1),
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.24),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    final clean = s.replaceAll('.', '');
    return clean[0].toUpperCase() + clean.substring(1);
  }
}

class _SearchableComboField extends StatelessWidget {
  const _SearchableComboField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.options,
    required this.selectedValue,
    required this.isOpen,
    required this.enabled,
    required this.isDark,
    required this.emptyText,
    required this.trLower,
    required this.onToggle,
    required this.onFocusOpen,
    required this.onChanged,
    required this.onSelected,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final List<String> options;
  final String? selectedValue;
  final bool isOpen;
  final bool enabled;
  final bool isDark;
  final String emptyText;
  final String Function(String) trLower;
  final VoidCallback onToggle;
  final VoidCallback onFocusOpen;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final query = trLower(controller.text.trim());
    final hasExactMatch =
        query.isNotEmpty && options.any((o) => trLower(o) == query);
    final filtered = (query.isNotEmpty && !hasExactMatch)
        ? options.where((o) => trLower(o).contains(query)).toList()
        : options;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 6),
        Opacity(
          opacity: enabled ? 1.0 : 0.52,
          child: TextField(
            controller: controller,
            enabled: enabled,
            onTap: enabled ? onFocusOpen : null,
            onChanged: enabled ? onChanged : null,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white : AppTheme.midnightNavy,
            ),
            decoration: InputDecoration(
              hintText: hint,
              fillColor: isDark ? const Color(0xFF101B32) : Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: isOpen
                      ? AppTheme.skyAccent
                      : (isDark
                          ? AppTheme.skyLight.withValues(alpha: 0.22)
                          : const Color(0xFFCBD5E1)),
                  width: isOpen ? 1.6 : 1.1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(
                  color: AppTheme.skyAccent,
                  width: 1.6,
                ),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: isDark
                      ? AppTheme.borderNavy.withValues(alpha: 0.7)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              suffixIcon: IconButton(
                onPressed: enabled ? onToggle : null,
                icon: AnimatedRotation(
                  turns: isOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: isOpen ? AppTheme.skyLight : AppTheme.mutedSlate,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (isOpen && enabled) ...[
          const SizedBox(height: 6),
          Container(
            constraints: const BoxConstraints(maxHeight: 210),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF132038) : Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: isDark
                    ? AppTheme.skyLight.withValues(alpha: 0.3)
                    : const Color(0xFFCBD5E1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Text(
                      options.isEmpty ? emptyText : 'Eşleşen kayıt bulunamadı',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.mutedSlate,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      color: isDark
                          ? AppTheme.borderNavy.withValues(alpha: 0.5)
                          : const Color(0xFFF1F5F9),
                    ),
                    itemBuilder: (_, idx) {
                      final opt = filtered[idx];
                      final isSel = selectedValue == opt;
                      return InkWell(
                        onTap: () => onSelected(opt),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          color: isSel
                              ? AppTheme.skyAccent
                                  .withValues(alpha: isDark ? 0.16 : 0.1)
                              : Colors.transparent,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  opt,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSel
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSel
                                        ? (isDark
                                            ? AppTheme.skyLight
                                            : const Color(0xFF0284C7))
                                        : (isDark
                                            ? AppTheme.silverText
                                            : AppTheme.midnightNavy),
                                  ),
                                ),
                              ),
                              if (isSel)
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: isDark
                                      ? AppTheme.skyLight
                                      : const Color(0xFF0284C7),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }
}
