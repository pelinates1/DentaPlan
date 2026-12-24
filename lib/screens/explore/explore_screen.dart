import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/tooth_logo.dart';

enum _ExploreTab { doctors, clinics }

enum _ExploreSort {
  highest('En Yüksek Puan'),
  lowest('En Düşük Puan'),
  popular('En Çok Tercih Edilen');

  const _ExploreSort(this.label);
  final String label;
}

/// S05 — Explore & Post-Visit Star Rating Screen (Keşfet)
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _searchCtrl = TextEditingController();
  final _sortLink = LayerLink();
  final _sortPortalCtrl = OverlayPortalController();
  final _sortButtonKey = GlobalKey();
  _ExploreTab _activeTab = _ExploreTab.doctors;
  _ExploreSort _sort = _ExploreSort.highest;
  bool _sortOpen = false;
  double _sortButtonWidth = 235;
  String _search = '';

  String? _alertMessage;
  bool _alertIsSuccess = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _clearAlert() {
    if (_alertMessage != null) {
      _alertMessage = null;
      _alertIsSuccess = false;
    }
  }

  void _closeSortMenu() {
    if (_sortPortalCtrl.isShowing) {
      _sortPortalCtrl.hide();
    }
    if (_sortOpen) {
      setState(() => _sortOpen = false);
    }
  }

  void _toggleSortMenu() {
    _clearAlert();
    if (_sortPortalCtrl.isShowing) {
      _sortPortalCtrl.hide();
      setState(() => _sortOpen = false);
      return;
    }
    final box =
        _sortButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      _sortButtonWidth = box.size.width;
    }
    _sortPortalCtrl.show();
    setState(() => _sortOpen = true);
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

  Future<void> _openStarDialog({
    required String targetType,
    required String targetId,
    required String title,
    required String subtitle,
    required int? existingStars,
  }) async {
    _closeSortMenu();
    setState(() {
      _clearAlert();
    });

    final picked = await showDialog<int>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (_) => _StarRatingDialog(
        title: title,
        subtitle: subtitle,
        initialStars: existingStars ?? 0,
      ),
    );

    if (picked == null || picked < 1 || picked > 5 || !mounted) return;

    try {
      await ref.read(communicationRepositoryProvider).upsertStarRating(
            targetType: targetType,
            targetId: targetId,
            stars: picked,
          );
      ref.invalidate(dentistsProvider);
      ref.invalidate(clinicsProvider);
      ref.invalidate(myRatingsProvider);

      if (!mounted) return;
      final isUpdate = existingStars != null && existingStars > 0;
      setState(() {
        _alertIsSuccess = true;
        _alertMessage = isUpdate
            ? '$title için puanınız $picked yıldız olarak güncellendi.'
            : '$title için $picked yıldız puanınız kaydedildi.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _alertIsSuccess = false;
        _alertMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final dentistsAsync = ref.watch(dentistsProvider);
    final clinicsAsync = ref.watch(clinicsProvider);
    final appointmentsAsync = ref.watch(appointmentsProvider);
    final myRatingsAsync = ref.watch(myRatingsProvider);
    final popularityAsync = ref.watch(popularityCountsProvider);

    final dentists = dentistsAsync.valueOrNull ?? const <DentistProfile>[];
    final clinics = clinicsAsync.valueOrNull ?? const <Clinic>[];
    final appointments = appointmentsAsync.valueOrNull ?? const <Appointment>[];
    final myRatings = myRatingsAsync.valueOrNull ?? const MyStarRatings();
    final popularity = popularityAsync.valueOrNull ??
        const <String, Map<String, int>>{'doctors': {}, 'clinics': {}};
    final doctorVisits = popularity['doctors'] ?? const <String, int>{};
    final clinicVisits = popularity['clinics'] ?? const <String, int>{};

    // Only patients who actually completed an appointment can rate that doctor/clinic
    final isPatient = user?.isPatient ?? false;
    final completedDoctorIds = <String>{};
    final completedClinicIds = <String>{};
    if (isPatient && user != null) {
      for (final a in appointments) {
        if (a.patientId == user.id && a.status == AppointmentStatus.completed) {
          if (a.dentistId.isNotEmpty) completedDoctorIds.add(a.dentistId);
          if (a.clinicId.isNotEmpty) completedClinicIds.add(a.clinicId);
        }
      }
    }

    final q = _trLower(_search.trim());

    final filteredDoctors = dentists.where((d) {
      if (q.isEmpty) return true;
      return _trLower(d.fullName).contains(q) ||
          _trLower(d.specialty).contains(q) ||
          _trLower(d.clinicName).contains(q);
    }).toList()
      ..sort((a, b) {
        switch (_sort) {
          case _ExploreSort.highest:
            final cmp = b.ratingAvg.compareTo(a.ratingAvg);
            return cmp != 0 ? cmp : b.ratingCount.compareTo(a.ratingCount);
          case _ExploreSort.lowest:
            final cmp = a.ratingAvg.compareTo(b.ratingAvg);
            return cmp != 0 ? cmp : a.ratingCount.compareTo(b.ratingCount);
          case _ExploreSort.popular:
            final aVisits = doctorVisits[a.userId] ?? 0;
            final bVisits = doctorVisits[b.userId] ?? 0;
            final cmp = bVisits.compareTo(aVisits);
            if (cmp != 0) return cmp;
            final avgCmp = b.ratingAvg.compareTo(a.ratingAvg);
            return avgCmp != 0
                ? avgCmp
                : b.ratingCount.compareTo(a.ratingCount);
        }
      });

    final filteredClinics = clinics.where((c) {
      if (q.isEmpty) return true;
      return _trLower(c.name).contains(q) ||
          _trLower(c.city).contains(q) ||
          _trLower(c.district).contains(q);
    }).toList()
      ..sort((a, b) {
        switch (_sort) {
          case _ExploreSort.highest:
            final cmp = b.ratingAvg.compareTo(a.ratingAvg);
            return cmp != 0 ? cmp : b.ratingCount.compareTo(a.ratingCount);
          case _ExploreSort.lowest:
            final cmp = a.ratingAvg.compareTo(b.ratingAvg);
            return cmp != 0 ? cmp : a.ratingCount.compareTo(b.ratingCount);
          case _ExploreSort.popular:
            final aVisits = clinicVisits[a.id] ?? 0;
            final bVisits = clinicVisits[b.id] ?? 0;
            final cmp = bVisits.compareTo(aVisits);
            if (cmp != 0) return cmp;
            final avgCmp = b.ratingAvg.compareTo(a.ratingAvg);
            return avgCmp != 0
                ? avgCmp
                : b.ratingCount.compareTo(a.ratingCount);
        }
      });

    final isLoading =
        (_activeTab == _ExploreTab.doctors && dentistsAsync.isLoading) ||
            (_activeTab == _ExploreTab.clinics && clinicsAsync.isLoading);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 720;
    final hPad = isWide ? 28.0 : 16.0;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        _closeSortMenu();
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
        body: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(dentistsProvider);
            ref.invalidate(clinicsProvider);
            ref.invalidate(myRatingsProvider);
            ref.invalidate(appointmentsProvider);
            ref.invalidate(popularityCountsProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(hPad, 22, hPad, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header + Doktorlar / Klinikler segmented toggle
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Text(
                      'Keşfet',
                      style: TextStyle(
                        fontSize: isWide ? 24 : 21,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppTheme.midnightNavy,
                        letterSpacing: -0.3,
                      ),
                    ),
                    _SegmentedToggle(
                      activeTab: _activeTab,
                      isDark: isDark,
                      onChanged: (tab) {
                        _closeSortMenu();
                        setState(() {
                          _clearAlert();
                          _activeTab = tab;
                        });
                      },
                    ),
                  ],
                ),

                if (_alertMessage != null) ...[
                  const SizedBox(height: 14),
                  AuthAlertBanner(
                    message: _alertMessage!,
                    isSuccess: _alertIsSuccess,
                  ),
                ],
                const SizedBox(height: 16),

                // Search + Collapsible Sort Dropdown on single row (wide) or stacked (mobile)
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildSearchField(isDark)),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 235,
                        child: _buildSortDropdown(isDark),
                      ),
                    ],
                  )
                else ...[
                  _buildSearchField(isDark),
                  const SizedBox(height: 10),
                  _buildSortDropdown(isDark),
                ],

                const SizedBox(height: 18),

                // Content List (Puan Şeritleri)
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_activeTab == _ExploreTab.doctors &&
                    dentistsAsync.hasError)
                  _errorCard(
                    isDark,
                    dentistsAsync.error.toString(),
                    () => ref.invalidate(dentistsProvider),
                  )
                else if (_activeTab == _ExploreTab.clinics &&
                    clinicsAsync.hasError)
                  _errorCard(
                    isDark,
                    clinicsAsync.error.toString(),
                    () => ref.invalidate(clinicsProvider),
                  )
                else if (_activeTab == _ExploreTab.doctors)
                  _buildDoctorsList(
                    doctors: filteredDoctors,
                    isDark: isDark,
                    isCompact: width < 560,
                    isPatient: isPatient,
                    completedDoctorIds: completedDoctorIds,
                    myDoctorRatings: myRatings.doctorRatings,
                  )
                else
                  _buildClinicsList(
                    clinics: filteredClinics,
                    isDark: isDark,
                    isCompact: width < 560,
                    isPatient: isPatient,
                    completedClinicIds: completedClinicIds,
                    myClinicRatings: myRatings.clinicRatings,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField(bool isDark) {
    return TextField(
      controller: _searchCtrl,
      onChanged: (v) => setState(() {
        _clearAlert();
        _search = v;
      }),
      style: TextStyle(
        fontSize: 14,
        color: isDark ? Colors.white : AppTheme.midnightNavy,
      ),
      decoration: InputDecoration(
        hintText: 'Doktor, bölüm veya klinik ara...',
        fillColor: isDark ? const Color(0xFF101B32) : Colors.white,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: _search.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() => _search = '');
                },
                icon: const Icon(Icons.close_rounded, size: 18),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(
            color: isDark
                ? AppTheme.skyLight.withValues(alpha: 0.22)
                : const Color(0xFFCBD5E1),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppTheme.skyAccent, width: 1.6),
        ),
      ),
    );
  }

  Widget _buildSortDropdown(bool isDark) {
    return CompositedTransformTarget(
      link: _sortLink,
      child: OverlayPortal(
        controller: _sortPortalCtrl,
        overlayChildBuilder: (overlayCtx) => Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeSortMenu,
              ),
            ),
            CompositedTransformFollower(
              link: _sortLink,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomLeft,
              followerAnchor: Alignment.topLeft,
              offset: const Offset(0, 6),
              child: Material(
                color: Colors.transparent,
                child: SizedBox(
                  width: _sortButtonWidth,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF132038) : Colors.white,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: isDark
                            ? AppTheme.skyLight.withValues(alpha: 0.35)
                            : const Color(0xFFCBD5E1),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.45 : 0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: _ExploreSort.values.map((opt) {
                          final isSel = _sort == opt;
                          return InkWell(
                            onTap: () {
                              _closeSortMenu();
                              setState(() => _sort = opt);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              color: isSel
                                  ? AppTheme.skyAccent
                                      .withValues(alpha: isDark ? 0.18 : 0.1)
                                  : Colors.transparent,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      opt.label,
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
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        child: InkWell(
          key: _sortButtonKey,
          borderRadius: BorderRadius.circular(13),
          onTap: _toggleSortMenu,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF101B32) : Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: _sortOpen
                    ? AppTheme.skyAccent
                    : (isDark
                        ? AppTheme.skyLight.withValues(alpha: 0.22)
                        : const Color(0xFFCBD5E1)),
                width: _sortOpen ? 1.6 : 1.1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.sort_rounded,
                  size: 18,
                  color: isDark ? AppTheme.skyAccent : const Color(0xFF0284C7),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _sort.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppTheme.midnightNavy,
                    ),
                  ),
                ),
                AnimatedRotation(
                  turns: _sortOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: _sortOpen ? AppTheme.skyLight : AppTheme.mutedSlate,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDoctorsList({
    required List<DentistProfile> doctors,
    required bool isDark,
    required bool isCompact,
    required bool isPatient,
    required Set<String> completedDoctorIds,
    required Map<String, int> myDoctorRatings,
  }) {
    if (doctors.isEmpty) {
      return _emptyCard(isDark, 'Eşleşen doktor bulunamadı.');
    }

    return Column(
      children: List.generate(doctors.length, (i) {
        final d = doctors[i];
        final canRate = isPatient && completedDoctorIds.contains(d.userId);
        final myStars = myDoctorRatings[d.userId];
        return Padding(
          padding: EdgeInsets.only(bottom: i < doctors.length - 1 ? 12 : 0),
          child: _RatingStripCard(
            title: d.fullName,
            accentLine: d.specialty,
            metaLine: d.clinicName.isNotEmpty ? d.clinicName : d.workingDays,
            ratingAvg: d.ratingAvg,
            ratingCount: d.ratingCount,
            isDark: isDark,
            isCompact: isCompact,
            showRateControl: isPatient,
            canRate: canRate,
            myRating: myStars,
            onRateTap: canRate
                ? () => _openStarDialog(
                      targetType: 'doctor',
                      targetId: d.userId,
                      title: d.fullName,
                      subtitle: d.specialty,
                      existingStars: myStars,
                    )
                : null,
          ),
        );
      }),
    );
  }

  Widget _buildClinicsList({
    required List<Clinic> clinics,
    required bool isDark,
    required bool isCompact,
    required bool isPatient,
    required Set<String> completedClinicIds,
    required Map<String, int> myClinicRatings,
  }) {
    if (clinics.isEmpty) {
      return _emptyCard(isDark, 'Eşleşen klinik bulunamadı.');
    }

    return Column(
      children: List.generate(clinics.length, (i) {
        final c = clinics[i];
        final canRate = isPatient && completedClinicIds.contains(c.id);
        final myStars = myClinicRatings[c.id];
        final location = [
          if (c.district.isNotEmpty) c.district,
          if (c.city.isNotEmpty) c.city,
        ].join(', ');

        return Padding(
          padding: EdgeInsets.only(bottom: i < clinics.length - 1 ? 12 : 0),
          child: _RatingStripCard(
            title: c.name,
            accentLine: location.isNotEmpty ? location : c.address,
            metaLine: c.workingHours,
            ratingAvg: c.ratingAvg,
            ratingCount: c.ratingCount,
            isDark: isDark,
            isCompact: isCompact,
            showRateControl: isPatient,
            canRate: canRate,
            myRating: myStars,
            onRateTap: canRate
                ? () => _openStarDialog(
                      targetType: 'clinic',
                      targetId: c.id,
                      title: c.name,
                      subtitle: location,
                      existingStars: myStars,
                    )
                : null,
          ),
        );
      }),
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

  Widget _emptyCard(bool isDark, String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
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
        message,
        style: const TextStyle(
          fontSize: 14,
          color: AppTheme.mutedSlate,
        ),
      ),
    );
  }
}

class _SegmentedToggle extends StatelessWidget {
  const _SegmentedToggle({
    required this.activeTab,
    required this.isDark,
    required this.onChanged,
  });

  final _ExploreTab activeTab;
  final bool isDark;
  final ValueChanged<_ExploreTab> onChanged;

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
            label: 'Doktorlar',
            selected: activeTab == _ExploreTab.doctors,
            onTap: () => onChanged(_ExploreTab.doctors),
          ),
          const SizedBox(width: 4),
          _pill(
            label: 'Klinikler',
            selected: activeTab == _ExploreTab.clinics,
            onTap: () => onChanged(_ExploreTab.clinics),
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

class _RatingStripCard extends StatelessWidget {
  const _RatingStripCard({
    required this.title,
    required this.accentLine,
    required this.metaLine,
    required this.ratingAvg,
    required this.ratingCount,
    required this.isDark,
    required this.isCompact,
    required this.showRateControl,
    required this.canRate,
    required this.myRating,
    required this.onRateTap,
  });

  final String title;
  final String accentLine;
  final String metaLine;
  final double ratingAvg;
  final int ratingCount;
  final bool isDark;
  final bool isCompact;
  final bool showRateControl;
  final bool canRate;
  final int? myRating;
  final VoidCallback? onRateTap;

  @override
  Widget build(BuildContext context) {
    final hasScore = ratingCount > 0;
    final filledStars = hasScore ? ratingAvg.round().clamp(0, 5) : 0;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceSlate : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? AppTheme.skyLight.withValues(alpha: 0.22)
              : const Color(0xFFCBD5E1),
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Cobalt-to-Ice-Blue Score Block
              Container(
                width: 96,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 19,
                          color: Color(0xFFFBBF24),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          hasScore ? ratingAvg.toStringAsFixed(1) : '—',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hasScore ? '$ratingCount oy' : 'Oy yok',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                    ),
                  ],
                ),
              ),

              // Middle Info + Right Action
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: _buildMiddleAndAction(filledStars),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiddleAndAction(int filledStars) {
    final infoColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : AppTheme.midnightNavy,
          ),
        ),
        if (accentLine.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            accentLine,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
            ),
          ),
        ],
        const SizedBox(height: 6),
        Row(
          children: [
            for (int s = 1; s <= 5; s++)
              Icon(
                Icons.star_rounded,
                size: 15,
                color: s <= filledStars
                    ? const Color(0xFFFBBF24)
                    : (isDark
                        ? const Color(0xFF475569)
                        : const Color(0xFFCBD5E1)),
              ),
            if (metaLine.isNotEmpty) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  metaLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.mutedSlate,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );

    final actionWidget = showRateControl ? _buildActionChip() : null;

    if (isCompact && actionWidget != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          infoColumn,
          const SizedBox(height: 10),
          actionWidget,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: infoColumn),
        if (actionWidget != null) ...[
          const SizedBox(width: 12),
          actionWidget,
        ],
      ],
    );
  }

  Widget _buildActionChip() {
    if (!canRate) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF0C1526).withValues(alpha: 0.75)
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isDark
                ? const Color(0xFF334155).withValues(alpha: 0.7)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: const Text(
          'Randevu sonrası puanlanır',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
      );
    }

    final hasRated = myRating != null && myRating! > 0;
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onRateTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: hasRated
              ? const Color(0xFFFBBF24).withValues(alpha: 0.14)
              : AppTheme.skyAccent.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: hasRated
                ? const Color(0xFFFBBF24).withValues(alpha: 0.5)
                : AppTheme.skyLight.withValues(alpha: 0.42),
          ),
        ),
        child: Text(
          hasRated ? 'Puanın: $myRating ★ · Değiştir' : 'Puan Ver',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: hasRated
                ? const Color(0xFFFCD34D)
                : (isDark ? AppTheme.skyLight : const Color(0xFF0284C7)),
          ),
        ),
      ),
    );
  }
}

class _StarRatingDialog extends StatefulWidget {
  const _StarRatingDialog({
    required this.title,
    required this.subtitle,
    required this.initialStars,
  });

  final String title;
  final String subtitle;
  final int initialStars;

  @override
  State<_StarRatingDialog> createState() => _StarRatingDialogState();
}

class _StarRatingDialogState extends State<_StarRatingDialog> {
  late int _picked = widget.initialStars;
  int _hovered = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayStars = _hovered > 0 ? _hovered : _picked;
    final isUpdate = widget.initialStars > 0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppTheme.midnightNavy : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark
                  ? AppTheme.skyLight.withValues(alpha: 0.28)
                  : const Color(0xFFCBD5E1),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with top-right X
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Puan Ver',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppTheme.midnightNavy,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: isDark
                            ? AppTheme.silverText
                            : AppTheme.midnightNavy,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                color: isDark
                    ? AppTheme.skyLight.withValues(alpha: 0.14)
                    : const Color(0xFFE2E8F0),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                child: Column(
                  children: [
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppTheme.midnightNavy,
                      ),
                    ),
                    if (widget.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark
                              ? AppTheme.skyLight
                              : const Color(0xFF0284C7),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    // Interactive 5 Stars
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final starValue = index + 1;
                        final lit = starValue <= displayStars;
                        return MouseRegion(
                          cursor: SystemMouseCursors.click,
                          onEnter: (_) => setState(() => _hovered = starValue),
                          onExit: (_) => setState(() => _hovered = 0),
                          child: GestureDetector(
                            onTap: () => setState(() => _picked = starValue),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(
                                Icons.star_rounded,
                                size: 38,
                                color: lit
                                    ? const Color(0xFFFBBF24)
                                    : (isDark
                                        ? const Color(0xFF475569)
                                        : const Color(0xFFCBD5E1)),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _picked > 0
                          ? '$_picked / 5 yıldız seçildi'
                          : '1 ile 5 arasında bir yıldız seçin',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.mutedSlate,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Save / Update Button
                    SizedBox(
                      width: double.infinity,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: _picked > 0
                              ? const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppTheme.cobaltBlue,
                                    AppTheme.iceBlue,
                                  ],
                                )
                              : null,
                          color: _picked > 0
                              ? null
                              : (isDark
                                  ? const Color(0xFF1E293B)
                                  : const Color(0xFFE2E8F0)),
                          borderRadius: BorderRadius.circular(14),
                          border: _picked > 0
                              ? Border.all(
                                  color:
                                      AppTheme.skyLight.withValues(alpha: 0.45),
                                )
                              : null,
                        ),
                        child: ElevatedButton(
                          onPressed: _picked > 0
                              ? () => Navigator.of(context).pop(_picked)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            disabledForegroundColor: const Color(0xFF64748B),
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            isUpdate ? 'Puanı Güncelle' : 'Puanı Kaydet',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
