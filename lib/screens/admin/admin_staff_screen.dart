import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/rbac_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/clinic_models.dart';
import '../../providers/app_providers.dart';
import '../../repositories/admin_repository.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/denta_app_bar.dart';
import '../../widgets/status_badge.dart';

enum _StaffRoleFilter { all, dentist, secretary }

enum _StaffStatusFilter { all, active, passive }

/// Admin Left Tab — Personel Yönetimi (Diş Hekimi & Sekreter Ekleme, Aktif/Pasif, Silme)
class AdminStaffScreen extends ConsumerStatefulWidget {
  const AdminStaffScreen({super.key});

  @override
  ConsumerState<AdminStaffScreen> createState() => _AdminStaffScreenState();
}

class _AdminStaffScreenState extends ConsumerState<AdminStaffScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  _StaffRoleFilter _roleFilter = _StaffRoleFilter.all;
  _StaffStatusFilter _statusFilter = _StaffStatusFilter.all;
  String? _busyId;
  String? _alertMessage;
  bool _alertIsSuccess = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final cleaned = name.replaceFirst(RegExp(r'^Dr\.?\s*', caseSensitive: false), '').trim();
    final parts = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _toggleStatus(StaffMember member) async {
    if (_busyId != null) return;
    setState(() {
      _busyId = member.id;
      _alertMessage = null;
    });
    try {
      final activate = !member.isActive;
      await ref.read(adminRepositoryProvider).updateStaffStatus(
            userId: member.id,
            activate: activate,
          );
      ref.invalidate(staffMembersProvider);
      ref.invalidate(dentistsProvider);
      ref.invalidate(weeklyAuditLogsProvider);
      ref.invalidate(clinicAnalyticsProvider);
      if (!mounted) return;
      setState(() {
        _alertMessage = activate
            ? '${member.fullName} aktif edildi.'
            : '${member.fullName} pasife alındı.';
        _alertIsSuccess = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _alertMessage = e.toString();
        _alertIsSuccess = false;
      });
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _confirmDelete(StaffMember member) async {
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
                  'Personeli Sil',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppTheme.midnightNavy,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${member.fullName} (${member.email}) hesabını silmek istediğinize emin misiniz? Bu işlem geri alınamaz.',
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
                          'Sil',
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
    if (ok != true) return;

    setState(() {
      _busyId = member.id;
      _alertMessage = null;
    });
    try {
      await ref.read(adminRepositoryProvider).deleteStaff(userId: member.id);
      ref.invalidate(staffMembersProvider);
      ref.invalidate(dentistsProvider);
      ref.invalidate(weeklyAuditLogsProvider);
      ref.invalidate(clinicAnalyticsProvider);
      if (!mounted) return;
      setState(() {
        _alertMessage = '${member.fullName} personel kaydı silindi.';
        _alertIsSuccess = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _alertMessage = e.toString();
        _alertIsSuccess = false;
      });
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _openAddStaffDialog() async {
    final clinics = await ref.read(clinicsProvider.future);
    if (!mounted) return;
    final myClinicId = ref.read(currentUserProvider).valueOrNull?.clinicId;
    final scopedClinics = (myClinicId != null && myClinicId.isNotEmpty)
        ? clinics.where((c) => c.id == myClinicId).toList()
        : clinics;

    final result = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (_) => _AddStaffDialog(
        clinics: scopedClinics.isNotEmpty ? scopedClinics : clinics,
      ),
    );

    if (result != null && mounted) {
      ref.invalidate(staffMembersProvider);
      ref.invalidate(dentistsProvider);
      ref.invalidate(weeklyAuditLogsProvider);
      ref.invalidate(clinicAnalyticsProvider);
      setState(() {
        _alertMessage = result;
        _alertIsSuccess = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final adminUser = ref.watch(currentUserProvider).valueOrNull;
    final myClinicId = adminUser?.clinicId;
    final staffAsync = ref.watch(staffMembersProvider);
    final rawStaff = staffAsync.valueOrNull ?? const <StaffMember>[];
    final allStaff = (myClinicId != null && myClinicId.isNotEmpty)
        ? rawStaff.where((s) => s.clinicId == myClinicId).toList()
        : rawStaff;

    final drCount = allStaff.where((s) => s.isDentist).length;
    final secCount = allStaff.where((s) => s.isSecretary).length;

    final rolePool = allStaff.where((s) {
      if (_roleFilter == _StaffRoleFilter.dentist) return s.isDentist;
      if (_roleFilter == _StaffRoleFilter.secretary) return s.isSecretary;
      return true;
    }).toList();

    final activeCnt = rolePool.where((s) => s.isActive).length;
    final passiveCnt = rolePool.where((s) => !s.isActive).length;

    final query = _searchCtrl.text.trim().toLowerCase();
    final shown = rolePool.where((s) {
      if (_statusFilter == _StaffStatusFilter.active && !s.isActive) {
        return false;
      }
      if (_statusFilter == _StaffStatusFilter.passive && s.isActive) {
        return false;
      }
      if (query.isEmpty) return true;
      return s.fullName.toLowerCase().contains(query) ||
          s.email.toLowerCase().contains(query) ||
          s.clinicName.toLowerCase().contains(query) ||
          s.specialty.toLowerCase().contains(query);
    }).toList();

    final isWide = MediaQuery.sizeOf(context).width >= 820;
    final hPad = isWide ? 28.0 : 16.0;

    Widget roleCard({
      required String label,
      required int count,
      required Color color,
      required bool active,
      required VoidCallback onTap,
    }) {
      return InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: EdgeInsets.all(isWide ? 16 : 13),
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
                '$count',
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
          ref.invalidate(staffMembersProvider);
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 30),
          children: [
            // Header + Right-Aligned 3-Way Aktif/Pasif Switch + Add Staff Button
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Text(
                  'Personel Yönetimi',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.surfaceSlate : Colors.white,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: isDark
                              ? AppTheme.skyLight.withValues(alpha: 0.22)
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _SegPill(
                            label: 'Tümü (${rolePool.length})',
                            active: _statusFilter == _StaffStatusFilter.all,
                            onTap: () => setState(
                              () => _statusFilter = _StaffStatusFilter.all,
                            ),
                          ),
                          const SizedBox(width: 4),
                          _SegPill(
                            label: 'Aktif ($activeCnt)',
                            active: _statusFilter == _StaffStatusFilter.active,
                            onTap: () => setState(
                              () => _statusFilter = _StaffStatusFilter.active,
                            ),
                          ),
                          const SizedBox(width: 4),
                          _SegPill(
                            label: 'Pasif ($passiveCnt)',
                            active: _statusFilter == _StaffStatusFilter.passive,
                            onTap: () => setState(
                              () => _statusFilter = _StaffStatusFilter.passive,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _openAddStaffDialog,
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: const Text('Personel Ekle'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(148, 42),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 3 Clickable Role Cards
            Row(
              children: [
                Expanded(
                  child: roleCard(
                    label: 'Tüm Personel',
                    count: allStaff.length,
                    color: isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
                    active: _roleFilter == _StaffRoleFilter.all,
                    onTap: () =>
                        setState(() => _roleFilter = _StaffRoleFilter.all),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: roleCard(
                    label: 'Diş Hekimleri',
                    count: drCount,
                    color: const Color(0xFF22C55E),
                    active: _roleFilter == _StaffRoleFilter.dentist,
                    onTap: () =>
                        setState(() => _roleFilter = _StaffRoleFilter.dentist),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: roleCard(
                    label: 'Sekreterler',
                    count: secCount,
                    color: const Color(0xFFF59E0B),
                    active: _roleFilter == _StaffRoleFilter.secretary,
                    onTap: () => setState(
                      () => _roleFilter = _StaffRoleFilter.secretary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Full-Width Search
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Ad, e-posta, klinik veya uzmanlık ara...',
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
            if (staffAsync.hasError && allStaff.isEmpty) ...[
              const SizedBox(height: 14),
              AuthAlertBanner(
                message: 'Personel listesi yüklenemedi: ${staffAsync.error}',
              ),
            ],
            const SizedBox(height: 16),

            if (staffAsync.isLoading && allStaff.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 56),
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.skyAccent),
                ),
              )
            else if (shown.isEmpty)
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
                child: const Center(
                  child: Text(
                    'Bu filtreye uygun personel bulunamadı.',
                    style: TextStyle(color: AppTheme.mutedSlate),
                  ),
                ),
              )
            else
              ...shown.map((m) {
                final isBusy = _busyId == m.id;
                final subParts = <String>[
                  m.email,
                  if (m.clinicName.isNotEmpty) m.clinicName,
                  if (m.isDentist && m.specialty.isNotEmpty) m.specialty,
                ];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.surfaceSlate : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? AppTheme.skyLight.withValues(alpha: 0.22)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: !m.isActive
                                  ? null
                                  : LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: m.isSecretary
                                          ? const [
                                              Color(0xFF7C3AED),
                                              AppTheme.skyAccent,
                                            ]
                                          : const [
                                              AppTheme.cobaltBlue,
                                              AppTheme.iceBlue,
                                            ],
                                    ),
                              color: !m.isActive
                                  ? AppTheme.mutedSlate.withValues(alpha: 0.22)
                                  : null,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Text(
                              _initials(m.fullName),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: m.isActive
                                    ? Colors.white
                                    : AppTheme.mutedSlate,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isWide ? 480 : 230,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 7,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      m.fullName,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    StatusBadge(
                                      label: m.isDentist
                                          ? 'Diş Hekimi'
                                          : 'Sekreter',
                                      color: m.isDentist
                                          ? AppTheme.skyAccent
                                          : const Color(0xFFA78BFA),
                                    ),
                                    StatusBadge(
                                      label: m.isActive ? 'Aktif' : 'Pasif',
                                      color: m.isActive
                                          ? const Color(0xFF22C55E)
                                          : const Color(0xFFEF4444),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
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
                        ],
                      ),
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
                          children: [
                            _ActionChipButton(
                              label: m.isActive ? 'Pasife Al' : 'Aktif Et',
                              color: m.isActive
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFF22C55E),
                              onTap: () => _toggleStatus(m),
                            ),
                            _ActionChipButton(
                              label: 'Sil',
                              color: const Color(0xFFEF4444),
                              onTap: () => _confirmDelete(m),
                            ),
                          ],
                        ),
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

class _SegPill extends StatelessWidget {
  const _SegPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
                )
              : null,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppTheme.mutedSlate,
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
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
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

class _AddStaffDialog extends ConsumerStatefulWidget {
  const _AddStaffDialog({required this.clinics});

  final List<Clinic> clinics;

  @override
  ConsumerState<_AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends ConsumerState<_AddStaffDialog> {
  String _roleCode = AppRoleCode.dentist;
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _specCtrl =
      TextEditingController(text: 'Genel Diş Hekimliği');
  final TextEditingController _expCtrl = TextEditingController(text: '3');
  final TextEditingController _passCtrl =
      TextEditingController(text: 'Denta2026');
  late String? _clinicId =
      widget.clinics.isNotEmpty ? widget.clinics.first.id : null;
  bool _saving = false;
  String? _dialogErr;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _specCtrl.dispose();
    _expCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cleanInput = _nameCtrl.text
        .replaceFirst(RegExp(r'^Dr\.?\s*', caseSensitive: false), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '.');
    final previewEmail = cleanInput.isEmpty
        ? 'ad.soyad${CorporateEmailRules.domainForStaffRole(_roleCode)}'
        : CorporateEmailRules.buildStaffEmail(cleanInput, _roleCode);

    return Dialog(
      backgroundColor: isDark ? AppTheme.surfaceSlate : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: AppTheme.skyAccent.withValues(alpha: 0.42),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Yeni Personel Ekle',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (_dialogErr != null) ...[
                const SizedBox(height: 10),
                AuthAlertBanner(
                  message: _dialogErr!,
                  onDismissed: () => setState(() => _dialogErr = null),
                ),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0E1A30)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: isDark
                        ? AppTheme.skyLight.withValues(alpha: 0.2)
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SegPill(
                        label: 'Diş Hekimi',
                        active: _roleCode == AppRoleCode.dentist,
                        onTap: () =>
                            setState(() => _roleCode = AppRoleCode.dentist),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _SegPill(
                        label: 'Sekreter',
                        active: _roleCode == AppRoleCode.secretary,
                        onTap: () =>
                            setState(() => _roleCode = AppRoleCode.secretary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad',
                  hintText: 'Örn. Ahmet Yılmaz',
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.iceBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.skyAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'Kurumsal E-posta: $previewEmail',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color:
                        isDark ? AppTheme.skyLight : const Color(0xFF0369A1),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (widget.clinics.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: _clinicId,
                  dropdownColor: isDark ? AppTheme.midnightNavy : Colors.white,
                  decoration: const InputDecoration(labelText: 'Klinik'),
                  items: widget.clinics
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c.id,
                          child: Text(c.name, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _clinicId = v),
                ),
              if (_roleCode == AppRoleCode.dentist) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _specCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Uzmanlık Alanı',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _expCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Deneyim (Yıl)',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                decoration: const InputDecoration(
                  labelText: 'İlk Giriş Şifresi',
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Vazgeç'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            final rawName = _nameCtrl.text.trim();
                            if (rawName.isEmpty) {
                              setState(
                                () => _dialogErr = 'Lütfen ad soyad girin.',
                              );
                              return;
                            }
                            if (_passCtrl.text.trim().length < 6) {
                              setState(() {
                                _dialogErr =
                                    'İlk giriş şifresi en az 6 karakter olmalıdır.';
                              });
                              return;
                            }
                            final displayName =
                                _roleCode == AppRoleCode.dentist &&
                                        !rawName.toLowerCase().startsWith('dr.')
                                    ? 'Dr. $rawName'
                                    : rawName;

                            setState(() {
                              _saving = true;
                              _dialogErr = null;
                            });
                            try {
                              await ref
                                  .read(adminRepositoryProvider)
                                  .createStaffAccount(
                                    fullName: displayName,
                                    email: previewEmail,
                                    password: _passCtrl.text.trim(),
                                    roleCode: _roleCode,
                                    clinicId: _clinicId,
                                    specialty: _specCtrl.text.trim(),
                                    experienceYears:
                                        int.tryParse(_expCtrl.text.trim()) ?? 1,
                                  );
                              if (!context.mounted) return;
                              Navigator.of(context).pop(
                                '$displayName başarıyla eklendi ($previewEmail).',
                              );
                            } catch (e) {
                              if (!mounted) return;
                              setState(() {
                                _saving = false;
                                _dialogErr = e.toString();
                              });
                            }
                          },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(145, 42),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.deepInk,
                            ),
                          )
                        : const Text('Personeli Kaydet'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
