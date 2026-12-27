import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/denta_app_bar.dart';

enum _ProfileSubPage { info, medical, appointments, resetPassword }

/// S16 & S18 — Patient Profile Menu, Photo Upload, Medical History,
/// Appointments (with 24h & confirmed cancel rules), and OTP Password Reset.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const List<String> _bloodTypes = [
    '',
    'A Rh+',
    'A Rh-',
    'B Rh+',
    'B Rh-',
    'AB Rh+',
    'AB Rh-',
    '0 Rh+',
    '0 Rh-',
  ];

  _ProfileSubPage? _subPage;
  bool _showPastAppointments = false;

  // Personal info controllers
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _infoLoaded = false;

  // Medical profile controllers
  String _bloodType = '';
  final _allergiesCtrl = TextEditingController();
  final _chronicCtrl = TextEditingController();
  final _emergencyNameCtrl = TextEditingController();
  final _emergencyPhoneCtrl = TextEditingController();
  bool _medicalLoaded = false;

  // OTP Password reset state
  final _codeCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();
  bool _codeSent = false;
  bool _obscureNewPassword = true;

  bool _saving = false;
  bool _uploadingPhoto = false;
  String? _alertMessage;
  bool _alertIsSuccess = false;
  Timer? _alertTimer;

  @override
  void dispose() {
    _alertTimer?.cancel();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _allergiesCtrl.dispose();
    _chronicCtrl.dispose();
    _emergencyNameCtrl.dispose();
    _emergencyPhoneCtrl.dispose();
    _codeCtrl.dispose();
    _newPasswordCtrl.dispose();
    super.dispose();
  }

  void _clearAlert() {
    _alertTimer?.cancel();
    if (_alertMessage != null) {
      _alertMessage = null;
      _alertIsSuccess = false;
    }
  }

  void _showAlert(String message, {bool isSuccess = false}) {
    _alertTimer?.cancel();
    setState(() {
      _alertMessage = message;
      _alertIsSuccess = isSuccess;
    });
    _alertTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() {
        _alertMessage = null;
        _alertIsSuccess = false;
      });
    });
  }

  void _openSubPage(_ProfileSubPage page, UserProfile? user) {
    setState(() {
      _clearAlert();
      _subPage = page;
      if (page == _ProfileSubPage.info && user != null) {
        _nameCtrl.text = user.fullName;
        _phoneCtrl.text = user.phone.replaceAll(RegExp(r'\D'), '');
        _infoLoaded = true;
      }
      if (page == _ProfileSubPage.medical) {
        _medicalLoaded = false;
      }
      if (page == _ProfileSubPage.resetPassword) {
        _codeSent = false;
        _codeCtrl.clear();
        _newPasswordCtrl.clear();
      }
    });
  }

  Future<void> _pickAndUploadPhoto() async {
    setState(() {
      _clearAlert();
      _uploadingPhoto = true;
    });
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 320,
        maxHeight: 320,
        imageQuality: 75,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final b64 = base64Encode(bytes);
      final dataUrl = 'data:image/jpeg;base64,$b64';

      await ref.read(authRepositoryProvider).updateMyAvatar(dataUrl);
      await ref.read(currentUserProvider.notifier).refresh();

      if (!mounted) return;
      _showAlert('Profil fotoğrafınız güncellendi.', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      _showAlert(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _removePhoto() async {
    setState(() {
      _clearAlert();
      _uploadingPhoto = true;
    });
    try {
      await ref.read(authRepositoryProvider).updateMyAvatar('');
      await ref.read(currentUserProvider.notifier).refresh();
      if (!mounted) return;
      _showAlert('Profil fotoğrafınız kaldırıldı.', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      _showAlert(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _savePersonalInfo() async {
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');

    if (name.length < 3) {
      _showAlert('Lütfen geçerli bir ad soyad girin.');
      return;
    }
    if (phone.length != 11) {
      _showAlert('Telefon numarası 11 haneli olmalıdır (örn. 05XXXXXXXXX).');
      return;
    }

    setState(() {
      _saving = true;
      _clearAlert();
    });
    try {
      await ref.read(authRepositoryProvider).updateMyBasicProfile(
            fullName: name,
            phone: phone,
          );
      await ref.read(currentUserProvider.notifier).refresh();
      if (!mounted) return;
      _showAlert('Kişisel bilgileriniz kaydedildi.', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      _showAlert(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveMedicalProfile(String userId) async {
    final emPhone = _emergencyPhoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (emPhone.isNotEmpty && emPhone.length != 11) {
      _showAlert('Acil durum telefonu 11 haneli olmalıdır (örn. 05XXXXXXXXX).');
      return;
    }

    setState(() {
      _saving = true;
      _clearAlert();
    });
    try {
      await ref.read(authRepositoryProvider).savePatientMedicalProfile(
            PatientMedicalProfile(
              userId: userId,
              bloodType: _bloodType,
              allergies: _allergiesCtrl.text.trim(),
              chronicConditions: _chronicCtrl.text.trim(),
              emergencyContactName: _emergencyNameCtrl.text.trim(),
              emergencyContactPhone: emPhone,
            ),
          );
      ref.invalidate(patientMedicalProfileProvider(userId));
      if (!mounted) return;
      _showAlert('Tıbbi özgeçmiş bilgileriniz kaydedildi.', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      _showAlert(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancelAppointment(Appointment appt, String currentUserId) async {
    final confirmed = await _showConfirmDialog(
      title: 'Randevuyu İptal Et',
      message:
          '${appt.dentistName} ile ${DateFormat('d MMMM • HH:mm', 'tr_TR').format(appt.scheduledAt.toLocal())} tarihli randevunuzu iptal etmek istediğinize emin misiniz?',
      confirmLabel: 'İptal Et',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _saving = true;
      _clearAlert();
    });
    try {
      final notifyId =
          currentUserId == appt.patientId ? appt.dentistId : appt.patientId;
      await ref.read(appointmentRepositoryProvider).updateAppointmentStatus(
            appointmentId: appt.id,
            status: AppointmentStatus.cancelled,
            notifyUserId: notifyId,
          );
      ref.invalidate(appointmentsProvider);
      if (!mounted) return;
      _showAlert('Randevunuz iptal edildi.', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      _showAlert(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sendPasswordResetCode(String email) async {
    setState(() {
      _saving = true;
      _clearAlert();
    });
    try {
      await ref.read(authRepositoryProvider).sendPasswordChangeCode();
      if (!mounted) return;
      setState(() => _codeSent = true);
      _showAlert(
        '$email adresine 6 haneli doğrulama kodu gönderildi.',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      _showAlert(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _verifyAndChangePassword() async {
    final code = _codeCtrl.text.trim();
    final pw = _newPasswordCtrl.text;

    if (code.length < 6) {
      _showAlert('Lütfen e-postanıza gelen 6 haneli doğrulama kodunu girin.');
      return;
    }
    final hasLen = pw.length >= 8;
    final hasUpper = RegExp(r'[A-ZÇĞİÖŞÜ]').hasMatch(pw);
    final hasDigit = RegExp(r'\d').hasMatch(pw);
    if (!hasLen || !hasUpper || !hasDigit) {
      _showAlert(
        'Yeni şifre en az 8 karakter, 1 büyük harf ve 1 rakam içermelidir.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _clearAlert();
    });
    try {
      await ref.read(authRepositoryProvider).updatePasswordWithCode(
            code: code,
            newPassword: pw,
          );
      if (!mounted) return;
      setState(() {
        _codeSent = false;
        _codeCtrl.clear();
        _newPasswordCtrl.clear();
      });
      _showAlert('Şifreniz başarıyla güncellendi.', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      _showAlert(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    final ok = await _showConfirmDialog(
      title: 'Çıkış Yap',
      message: 'Oturumunuzu kapatmak istediğinize emin misiniz?',
      confirmLabel: 'Çıkış Yap',
    );
    if (!ok || !mounted) return;
    await ref.read(currentUserProvider.notifier).signOut();
    if (mounted) context.go('/login');
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final res = await showDialog<bool>(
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
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppTheme.midnightNavy,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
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
                        child: Text(
                          confirmLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700),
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
    return res == true;
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final medicalAsync = user != null
        ? ref.watch(patientMedicalProfileProvider(user.id))
        : const AsyncValue<PatientMedicalProfile?>.data(null);
    final appointmentsAsync = ref.watch(appointmentsProvider);

    final medical = medicalAsync.valueOrNull;
    final appointments = appointmentsAsync.valueOrNull ?? const <Appointment>[];

    if (user != null && !_infoLoaded && _subPage == _ProfileSubPage.info) {
      _nameCtrl.text = user.fullName;
      _phoneCtrl.text = user.phone.replaceAll(RegExp(r'\D'), '');
      _infoLoaded = true;
    }

    if (!_medicalLoaded &&
        _subPage == _ProfileSubPage.medical &&
        !medicalAsync.isLoading) {
      _medicalLoaded = true;
      _bloodType = _bloodTypes.contains(medical?.bloodType ?? '')
          ? (medical?.bloodType ?? '')
          : '';
      _allergiesCtrl.text = medical?.allergies ?? '';
      _chronicCtrl.text = medical?.chronicConditions ?? '';
      _emergencyNameCtrl.text = medical?.emergencyContactName ?? '';
      _emergencyPhoneCtrl.text =
          (medical?.emergencyContactPhone ?? '').replaceAll(RegExp(r'\D'), '');
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 720;
    final hPad = isWide ? 28.0 : 16.0;

    return Scaffold(
      appBar: const DentaAppBar(automaticallyImplyLeading: false),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(hPad, 22, hPad, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_subPage == null)
                    _buildMainMenu(
                      user: user,
                      medical: medical,
                      appointments: appointments,
                      isDark: isDark,
                    )
                  else
                    _buildSubPage(
                      page: _subPage!,
                      user: user,
                      appointments: appointments,
                      isDark: isDark,
                      isWide: isWide,
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildMainMenu({
    required UserProfile user,
    required PatientMedicalProfile? medical,
    required List<Appointment> appointments,
    required bool isDark,
  }) {
    final now = DateTime.now();
    final upcomingCount = appointments
        .where((a) =>
            (a.status == AppointmentStatus.confirmed ||
                a.status == AppointmentStatus.requested) &&
            a.scheduledAt.toLocal().isAfter(now.subtract(const Duration(hours: 1))))
        .length;
    final pastCount = appointments.length - upcomingCount;

    final medicalSubtitle = [
      if ((medical?.bloodType ?? '').isNotEmpty) medical!.bloodType,
      if ((medical?.allergies ?? '').isNotEmpty) medical!.allergies,
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_alertMessage != null) ...[
          AuthAlertBanner(
            message: _alertMessage!,
            isSuccess: _alertIsSuccess,
          ),
          const SizedBox(height: 16),
        ],

        // Profile Identity Card + Photo Upload
        _panel(
          isDark: isDark,
          child: Row(
            children: [
              GestureDetector(
                onTap: _uploadingPhoto ? null : _pickAndUploadPhoto,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _buildAvatar(user),
                    Positioned(
                      bottom: -2,
                      right: -2,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppTheme.iceBlue,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark ? AppTheme.surfaceSlate : Colors.white,
                            width: 2,
                          ),
                        ),
                        child: _uploadingPhoto
                            ? const Padding(
                                padding: EdgeInsets.all(5),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppTheme.midnightNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.mutedSlate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      children: [
                        InkWell(
                          onTap: _uploadingPhoto ? null : _pickAndUploadPhoto,
                          child: Text(
                            user.avatarUrl.isNotEmpty
                                ? 'Fotoğrafı Değiştir'
                                : 'Fotoğraf Ekle',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppTheme.skyLight
                                  : const Color(0xFF0284C7),
                            ),
                          ),
                        ),
                        if (user.avatarUrl.isNotEmpty)
                          InkWell(
                            onTap: _uploadingPhoto ? null : _removePhoto,
                            child: const Text(
                              'Kaldır',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFF87171),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Clean Menu List
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppTheme.surfaceSlate : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark
                  ? AppTheme.skyLight.withValues(alpha: 0.22)
                  : const Color(0xFFCBD5E1),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Column(
              children: [
                _menuRow(
                  icon: Icons.person_outline_rounded,
                  title: 'Kişisel Bilgiler',
                  subtitle: user.phone.isNotEmpty
                      ? user.phone
                      : 'Ad soyad ve telefon bilgileri',
                  isDark: isDark,
                  onTap: () => _openSubPage(_ProfileSubPage.info, user),
                ),
                _menuDivider(isDark),
                if (user.isPatient) ...[
                  _menuRow(
                    icon: Icons.medical_information_outlined,
                    title: 'Tıbbi Özgeçmiş',
                    subtitle: medicalSubtitle.isNotEmpty
                        ? medicalSubtitle
                        : 'Kan grubu, alerji ve acil durum bilgileri',
                    isDark: isDark,
                    onTap: () => _openSubPage(_ProfileSubPage.medical, user),
                  ),
                  _menuDivider(isDark),
                ],
                _menuRow(
                  icon: Icons.calendar_month_outlined,
                  title: 'Randevularım',
                  subtitle: '$upcomingCount yaklaşan · $pastCount geçmiş',
                  isDark: isDark,
                  onTap: () => _openSubPage(_ProfileSubPage.appointments, user),
                ),
                _menuDivider(isDark),
                _menuRow(
                  icon: Icons.lock_reset_rounded,
                  title: 'Şifre Sıfırlama',
                  subtitle: 'E-postanıza doğrulama kodu ile yeni şifre belirleyin',
                  isDark: isDark,
                  onTap: () => _openSubPage(_ProfileSubPage.resetPassword, user),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Sign Out Button
        OutlinedButton.icon(
          onPressed: _signOut,
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFF87171),
            backgroundColor: const Color(0xFFEF4444).withValues(alpha: 0.08),
            side: BorderSide(
              color: const Color(0xFFEF4444).withValues(alpha: 0.45),
            ),
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.logout_rounded, size: 19),
          label: const Text(
            'Güvenli Çıkış Yap',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar(UserProfile user) {
    Uint8List? memBytes;
    if (user.avatarUrl.startsWith('data:image')) {
      final comma = user.avatarUrl.indexOf(',');
      if (comma > 0) {
        try {
          memBytes = base64Decode(user.avatarUrl.substring(comma + 1));
        } catch (_) {}
      }
    }

    final parts = user.fullName.trim().split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : (user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'D');

    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: memBytes == null
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
              )
            : null,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.skyLight.withValues(alpha: 0.55),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.iceBlue.withValues(alpha: 0.25),
            blurRadius: 12,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.5),
        child: memBytes != null
            ? Image.memory(memBytes, fit: BoxFit.cover)
            : user.avatarUrl.startsWith('http')
                ? Image.network(user.avatarUrl, fit: BoxFit.cover)
                : Center(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
      ),
    );
  }

  Widget _menuRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.skyAccent.withValues(alpha: isDark ? 0.14 : 0.1),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppTheme.midnightNavy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.mutedSlate,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: AppTheme.mutedSlate,
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuDivider(bool isDark) {
    return Divider(
      height: 1,
      indent: 70,
      color: isDark
          ? AppTheme.skyLight.withValues(alpha: 0.12)
          : const Color(0xFFE2E8F0),
    );
  }

  Widget _buildSubPage({
    required _ProfileSubPage page,
    required UserProfile user,
    required List<Appointment> appointments,
    required bool isDark,
    required bool isWide,
  }) {
    final title = switch (page) {
      _ProfileSubPage.info => 'Kişisel Bilgiler',
      _ProfileSubPage.medical => 'Tıbbi Özgeçmiş',
      _ProfileSubPage.appointments => 'Randevularım',
      _ProfileSubPage.resetPassword => 'Şifre Sıfırlama',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Back arrow ONLY (no "Profil" text) + Subpage Title
        Row(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() {
                _clearAlert();
                _subPage = null;
              }),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.surfaceSlate : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? AppTheme.skyLight.withValues(alpha: 0.25)
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 17,
                  color: isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppTheme.midnightNavy,
              ),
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
        const SizedBox(height: 18),

        switch (page) {
          _ProfileSubPage.info => _buildPersonalInfoForm(user, isDark),
          _ProfileSubPage.medical => _buildMedicalForm(user.id, isDark, isWide),
          _ProfileSubPage.appointments =>
            _buildAppointmentsView(appointments, user.id, isDark),
          _ProfileSubPage.resetPassword => _buildResetPasswordView(user, isDark),
        },
      ],
    );
  }

  Widget _buildPersonalInfoForm(UserProfile user, bool isDark) {
    return _panel(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fieldLabel('Ad Soyad', isDark),
          const SizedBox(height: 6),
          TextField(
            controller: _nameCtrl,
            onChanged: (_) => setState(_clearAlert),
            decoration: _inputDeco(isDark, hint: 'Adınız ve Soyadınız'),
          ),
          const SizedBox(height: 14),
          _fieldLabel('Telefon', isDark),
          const SizedBox(height: 6),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            maxLength: 11,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(_clearAlert),
            decoration: _inputDeco(
              isDark,
              hint: '05XXXXXXXXX',
              hideCounter: true,
            ),
          ),
          const SizedBox(height: 14),
          _fieldLabel('E-posta', isDark),
          const SizedBox(height: 6),
          TextFormField(
            key: ValueKey('profile_email_${user.email}'),
            initialValue: user.email,
            enabled: false,
            decoration: _inputDeco(isDark),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: _primaryGradientButton(
              label: 'Değişiklikleri Kaydet',
              loading: _saving,
              onPressed: _savePersonalInfo,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicalForm(String userId, bool isDark, bool isWide) {
    final bloodField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel('Kan Grubu (opsiyonel)', isDark),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _bloodType,
          dropdownColor: isDark ? const Color(0xFF132038) : Colors.white,
          decoration: _inputDeco(isDark),
          items: _bloodTypes
              .map(
                (b) => DropdownMenuItem(
                  value: b,
                  child: Text(b.isEmpty ? 'Seçiniz' : b),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() {
            _clearAlert();
            _bloodType = v ?? '';
          }),
        ),
      ],
    );

    final allergyField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel('Alerjiler (opsiyonel)', isDark),
        const SizedBox(height: 6),
        TextField(
          controller: _allergiesCtrl,
          onChanged: (_) => setState(_clearAlert),
          decoration: _inputDeco(isDark, hint: 'Örn. Penisilin, lateks...'),
        ),
      ],
    );

    final emNameField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel('Acil Durum Kişisi Ad Soyad (opsiyonel)', isDark),
        const SizedBox(height: 6),
        TextField(
          controller: _emergencyNameCtrl,
          onChanged: (_) => setState(_clearAlert),
          decoration: _inputDeco(isDark, hint: 'Ad Soyad'),
        ),
      ],
    );

    final emPhoneField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel('Acil Durum Telefonu (opsiyonel)', isDark),
        const SizedBox(height: 6),
        TextField(
          controller: _emergencyPhoneCtrl,
          keyboardType: TextInputType.phone,
          maxLength: 11,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(_clearAlert),
          decoration: _inputDeco(
            isDark,
            hint: '05XXXXXXXXX',
            hideCounter: true,
          ),
        ),
      ],
    );

    return _panel(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: bloodField),
                const SizedBox(width: 14),
                Expanded(child: allergyField),
              ],
            )
          else ...[
            bloodField,
            const SizedBox(height: 14),
            allergyField,
          ],
          const SizedBox(height: 14),
          _fieldLabel('Kronik Hastalıklar (opsiyonel)', isDark),
          const SizedBox(height: 6),
          TextField(
            controller: _chronicCtrl,
            onChanged: (_) => setState(_clearAlert),
            decoration: _inputDeco(isDark, hint: 'Örn. Diyabet, tansiyon...'),
          ),
          const SizedBox(height: 14),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: emNameField),
                const SizedBox(width: 14),
                Expanded(child: emPhoneField),
              ],
            )
          else ...[
            emNameField,
            const SizedBox(height: 14),
            emPhoneField,
          ],
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: _primaryGradientButton(
              label: 'Özgeçmişi Kaydet',
              loading: _saving,
              onPressed: () => _saveMedicalProfile(userId),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentsView(
    List<Appointment> appointments,
    String currentUserId,
    bool isDark,
  ) {
    final now = DateTime.now();
    final upcoming = appointments
        .where((a) =>
            (a.status == AppointmentStatus.confirmed ||
                a.status == AppointmentStatus.requested) &&
            a.scheduledAt
                .toLocal()
                .isAfter(now.subtract(const Duration(hours: 1))))
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final past = appointments
        .where((a) => !upcoming.contains(a))
        .toList()
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

    final list = _showPastAppointments ? past : upcoming;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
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
                _tabPill(
                  label: 'Yaklaşan (${upcoming.length})',
                  selected: !_showPastAppointments,
                  isDark: isDark,
                  onTap: () => setState(() => _showPastAppointments = false),
                ),
                const SizedBox(width: 4),
                _tabPill(
                  label: 'Geçmiş (${past.length})',
                  selected: _showPastAppointments,
                  isDark: isDark,
                  onTap: () => setState(() => _showPastAppointments = true),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          _panel(
            isDark: isDark,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Bu bölümde randevu bulunmuyor.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppTheme.mutedSlate),
              ),
            ),
          )
        else
          ...list.map(
            (a) => _buildAppointmentCard(
              a,
              currentUserId,
              isDark,
              isPastSection: _showPastAppointments,
            ),
          ),
      ],
    );
  }

  Widget _buildAppointmentCard(
    Appointment a,
    String currentUserId,
    bool isDark, {
    required bool isPastSection,
  }) {
    final local = a.scheduledAt.toLocal();
    final dateStr = DateFormat('d MMMM yyyy', 'tr_TR').format(local);
    final timeStr = DateFormat('HH:mm', 'tr_TR').format(local);

    final isUpcomingRequested =
        !isPastSection && a.status == AppointmentStatus.requested;
    final canCancel = isUpcomingRequested &&
        local.difference(DateTime.now()) >= const Duration(hours: 24);
    final isWithin24Hours = isUpcomingRequested && !canCancel;

    // Past appointments whose 1-hour attendance window elapsed without completion/cancellation
    // display "Randevu saatiniz geçti" instead of "Onay Bekliyor" / "Onaylandı".
    final String badgeLabel;
    final Color badgeColor;
    if (a.isMissedWindow ||
        (isPastSection &&
            (a.status == AppointmentStatus.requested ||
                a.status == AppointmentStatus.confirmed))) {
      badgeLabel = 'Randevu saatiniz geçti';
      badgeColor = const Color(0xFF94A3B8);
    } else {
      badgeLabel = a.status.label;
      badgeColor = a.status.color;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _panel(
        isDark: isDark,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.dentistName.isNotEmpty ? a.dentistName : 'Diş Hekimi',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppTheme.midnightNavy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$dateStr · Saat $timeStr',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppTheme.skyLight
                              : const Color(0xFF0284C7),
                        ),
                      ),
                      if (a.clinicName.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          a.clinicName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.mutedSlate,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (canCancel)
                  OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () => _cancelAppointment(a, currentUserId),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFF87171),
                      side: BorderSide(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.5),
                      ),
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'İptal Et',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // Status Badge aligned LEFT; if upcoming within 24h, parenthesized note right underneath
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: badgeColor.withValues(alpha: 0.55),
                ),
              ),
              child: Text(
                badgeLabel,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: badgeColor,
                ),
              ),
            ),
            if (isWithin24Hours) ...[
              const SizedBox(height: 5),
              const Text(
                '(Son 24 saat — iptal edilemez)',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.mutedSlate,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResetPasswordView(UserProfile user, bool isDark) {
    final pw = _newPasswordCtrl.text;
    final hasLen = pw.length >= 8;
    final hasUpper = RegExp(r'[A-ZÇĞİÖŞÜ]').hasMatch(pw);
    final hasDigit = RegExp(r'\d').hasMatch(pw);

    return _panel(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fieldLabel('Kayıtlı E-posta', isDark),
          const SizedBox(height: 6),
          TextFormField(
            key: ValueKey('reset_email_${user.email}'),
            initialValue: user.email,
            enabled: false,
            decoration: _inputDeco(isDark),
          ),
          const SizedBox(height: 16),
          if (!_codeSent)
            _primaryGradientButton(
              label: 'Doğrulama Kodu Gönder',
              loading: _saving,
              fullWidth: true,
              onPressed: () => _sendPasswordResetCode(user.email),
            )
          else ...[
            _fieldLabel('E-postaya Gelen Doğrulama Kodu', isDark),
            const SizedBox(height: 6),
            TextField(
              controller: _codeCtrl,
              keyboardType: TextInputType.number,
              maxLength: 8,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(_clearAlert),
              style: const TextStyle(
                letterSpacing: 4,
                fontWeight: FontWeight.w700,
              ),
              decoration: _inputDeco(
                isDark,
                hint: '6 haneli kod',
                hideCounter: true,
              ),
            ),
            const SizedBox(height: 14),
            _fieldLabel('Yeni Şifre', isDark),
            const SizedBox(height: 6),
            TextField(
              controller: _newPasswordCtrl,
              obscureText: _obscureNewPassword,
              onChanged: (_) => setState(_clearAlert),
              decoration: _inputDeco(isDark, hint: 'Yeni şifreniz').copyWith(
                suffixIcon: IconButton(
                  onPressed: () => setState(
                    () => _obscureNewPassword = !_obscureNewPassword,
                  ),
                  icon: Icon(
                    _obscureNewPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _pwRuleChip('8+ karakter', hasLen),
                _pwRuleChip('1 büyük harf', hasUpper),
                _pwRuleChip('1 rakam', hasDigit),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                OutlinedButton(
                  onPressed:
                      _saving ? null : () => _sendPasswordResetCode(user.email),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Tekrar Gönder'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _primaryGradientButton(
                    label: 'Şifreyi Güncelle',
                    loading: _saving,
                    fullWidth: true,
                    onPressed: _verifyAndChangePassword,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _pwRuleChip(String text, bool ok) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: ok
            ? const Color(0xFF22C55E).withValues(alpha: 0.15)
            : AppTheme.borderNavy.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: ok
              ? const Color(0xFF22C55E).withValues(alpha: 0.5)
              : AppTheme.borderNavy,
        ),
      ),
      child: Text(
        ok ? '✓ $text' : text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: ok ? const Color(0xFF4ADE80) : AppTheme.mutedSlate,
        ),
      ),
    );
  }

  Widget _tabPill({
    required String label,
    required bool selected,
    required bool isDark,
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

  Widget _panel({required bool isDark, required Widget child}) {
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
      ),
      child: child,
    );
  }

  Widget _fieldLabel(String label, bool isDark) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
      ),
    );
  }

  InputDecoration _inputDeco(
    bool isDark, {
    String? hint,
    bool hideCounter = false,
  }) {
    return InputDecoration(
      hintText: hint,
      counterText: hideCounter ? '' : null,
      fillColor: isDark ? const Color(0xFF101B32) : const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(
          color: isDark
              ? AppTheme.borderNavy.withValues(alpha: 0.65)
              : const Color(0xFFE2E8F0),
        ),
      ),
    );
  }

  Widget _primaryGradientButton({
    required String label,
    required bool loading,
    required VoidCallback onPressed,
    bool fullWidth = false,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.cobaltBlue, AppTheme.iceBlue],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: AppTheme.skyLight.withValues(alpha: 0.5),
        ),
      ),
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          minimumSize: Size(fullWidth ? double.infinity : 0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}
