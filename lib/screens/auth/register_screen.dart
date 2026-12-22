import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/tooth_logo.dart';

/// S03 — Register Screen (Giriş Ekranı ile Birebir Uyumlu Tasarım)
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _alertMessage;
  bool _alertIsSuccess = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _alertMessage = null;
    });
    try {
      final profile = await ref.read(currentUserProvider.notifier).signUp(
            fullName: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
            phone: _phoneCtrl.text,
          );
      if (!mounted) return;
      if (profile != null) {
        context.go('/home');
      } else {
        setState(() {
          _alertMessage =
              'Kayıt başarılı! E-posta onay bağlantısını doğruladıktan sonra giriş yapabilirsiniz.';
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
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _ruleChip(String label, bool satisfied) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: satisfied
            ? AppTheme.iceBlue.withValues(alpha: 0.22)
            : AppTheme.skyAccent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: satisfied
              ? AppTheme.skyAccent
              : AppTheme.skyLight.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (satisfied) ...[
            const Icon(Icons.check_rounded, size: 13, color: AppTheme.skyLight),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: satisfied ? FontWeight.w700 : FontWeight.w500,
              color: satisfied ? AppTheme.skyLight : AppTheme.mutedSlate,
            ),
          ),
        ],
      ),
    );
  }

  void _clearAlert() {
    if (_alertMessage != null) {
      setState(() => _alertMessage = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pw = _passwordCtrl.text;
    final hasLen = pw.length >= 8;
    final hasUpper = RegExp(r'[A-ZÇĞİÖŞÜ]').hasMatch(pw);
    final hasDigit = RegExp(r'\d').hasMatch(pw);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: ToothLogo(size: 78)),
                    const SizedBox(height: 14),
                    Text(
                      'DentaPlan',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (_alertMessage != null) ...[
                      const SizedBox(height: 16),
                      AuthAlertBanner(
                        message: _alertMessage!,
                        isSuccess: _alertIsSuccess,
                      ),
                    ],
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          Validators.minLength(v, 3, label: 'Ad Soyad'),
                      onChanged: (_) => _clearAlert(),
                      decoration: const InputDecoration(
                        labelText: 'Ad Soyad',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: Validators.patientRegistrationEmail,
                      onChanged: (_) => _clearAlert(),
                      decoration: const InputDecoration(
                        labelText: 'E-posta Adresi',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      validator: Validators.phone,
                      onChanged: (_) => _clearAlert(),
                      decoration: const InputDecoration(
                        labelText: 'Telefon (Opsiyonel)',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      validator: Validators.password,
                      onChanged: (_) => setState(() => _alertMessage = null),
                      decoration: InputDecoration(
                        labelText: 'Şifre',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _ruleChip('8+ karakter', hasLen),
                        _ruleChip('1 büyük harf', hasUpper),
                        _ruleChip('1 rakam', hasDigit),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmCtrl,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      validator: (v) => v != _passwordCtrl.text
                          ? 'Şifreler eşleşmiyor.'
                          : null,
                      onChanged: (_) => _clearAlert(),
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Şifre Tekrar',
                        prefixIcon: const Icon(Icons.lock_reset_outlined),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscureConfirm = !_obscureConfirm,
                          ),
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppTheme.deepInk,
                              ),
                            )
                          : const Text('Kayıt Ol'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Zaten hesabınız var mı?'),
                        TextButton(
                          onPressed: () => context.go('/login'),
                          child: const Text('Giriş Yap'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
