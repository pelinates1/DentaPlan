import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/config/supabase_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../providers/app_providers.dart';
import '../../widgets/auth_alert_banner.dart';
import '../../widgets/tooth_logo.dart';

/// S02 — Login Screen
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static const _kRememberKey = 'dentaplan_remember_me';
  static const _kEmailKey = 'dentaplan_remembered_email';
  static const _kSecretKey = 'dentaplan_remembered_secret';

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _rememberMe = false;
  bool _isLoading = false;
  String? _alertMessage;
  bool _alertIsSuccess = false;

  @override
  void initState() {
    super.initState();
    _loadRememberedCredentials();
  }

  Future<void> _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool(_kRememberKey) ?? false;
    final savedEmail = prefs.getString(_kEmailKey) ?? '';
    final savedSecret = prefs.getString(_kSecretKey) ?? '';
    if (!mounted) return;
    if (remember && savedEmail.isNotEmpty) {
      String decodedPassword = '';
      if (savedSecret.isNotEmpty) {
        try {
          decodedPassword = utf8.decode(base64Decode(savedSecret));
        } catch (_) {
          decodedPassword = '';
        }
      }
      setState(() {
        _rememberMe = true;
        _emailCtrl.text = savedEmail;
        _passwordCtrl.text = decodedPassword;
      });
    }
  }

  Future<void> _persistRememberMe({
    required String email,
    required String password,
    required bool remember,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (remember) {
      await prefs.setBool(_kRememberKey, true);
      await prefs.setString(_kEmailKey, email);
      await prefs.setString(
        _kSecretKey,
        base64Encode(utf8.encode(password)),
      );
    } else {
      await prefs.setBool(_kRememberKey, false);
      await prefs.remove(_kEmailKey);
      await prefs.remove(_kSecretKey);
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final remember = _rememberMe;

    setState(() {
      _isLoading = true;
      _alertMessage = null;
    });
    try {
      await ref.read(currentUserProvider.notifier).signIn(email, password);
      await _persistRememberMe(
        email: email,
        password: password,
        remember: remember,
      );
      if (mounted) context.go('/home');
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

  Future<void> _showForgotPasswordDialog() async {
    final emailCtrl = TextEditingController(text: _emailCtrl.text);
    final dialogFormKey = GlobalKey<FormState>();
    bool sending = false;
    String? dialogAlert;
    bool dialogAlertSuccess = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              backgroundColor: theme.scaffoldBackgroundColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: theme.colorScheme.outline),
              ),
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
                  child: Form(
                    key: dialogFormKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.topRight,
                          child: IconButton(
                            tooltip: 'Kapat',
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: Icon(
                              Icons.close_rounded,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                        const Center(child: ToothLogo(size: 54)),
                        const SizedBox(height: 12),
                        Text(
                          'Şifre Sıfırlama',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (dialogAlert != null) ...[
                          const SizedBox(height: 14),
                          AuthAlertBanner(
                            message: dialogAlert!,
                            isSuccess: dialogAlertSuccess,
                          ),
                        ],
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          validator: Validators.email,
                          onChanged: (_) {
                            if (dialogAlert != null) {
                              setDialogState(() => dialogAlert = null);
                            }
                          },
                          decoration: const InputDecoration(
                            labelText: 'Kayıtlı E-posta',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: sending
                              ? null
                              : () async {
                                  if (!(dialogFormKey.currentState
                                          ?.validate() ??
                                      false)) {
                                    return;
                                  }
                                  setDialogState(() {
                                    sending = true;
                                    dialogAlert = null;
                                  });
                                  try {
                                    await ref
                                        .read(authRepositoryProvider)
                                        .resetPassword(emailCtrl.text);
                                    if (ctx.mounted) {
                                      setDialogState(() {
                                        sending = false;
                                        dialogAlert =
                                            'Şifre sıfırlama bağlantısı e-posta adresinize gönderildi.';
                                        dialogAlertSuccess = true;
                                      });
                                    }
                                  } catch (e) {
                                    if (ctx.mounted) {
                                      setDialogState(() {
                                        sending = false;
                                        dialogAlert = e.toString();
                                        dialogAlertSuccess = false;
                                      });
                                    }
                                  }
                                },
                          child: sending
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppTheme.deepInk,
                                  ),
                                )
                              : const Text('Bağlantı Gönder'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    Future<void>.delayed(const Duration(milliseconds: 300), emailCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                    if (!SupabaseConfig.isConfigured) ...[
                      const SizedBox(height: 16),
                      AuthAlertBanner(
                        message: SupabaseConfig.configError ??
                            'Supabase .env yapılandırması eksik.',
                      ),
                    ],
                    if (_alertMessage != null) ...[
                      const SizedBox(height: 16),
                      AuthAlertBanner(
                        message: _alertMessage!,
                        isSuccess: _alertIsSuccess,
                      ),
                    ],
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: Validators.email,
                      onChanged: (_) {
                        if (_alertMessage != null) {
                          setState(() => _alertMessage = null);
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'E-posta Adresi',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      validator: Validators.loginPassword,
                      onChanged: (_) {
                        if (_alertMessage != null) {
                          setState(() => _alertMessage = null);
                        }
                      },
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Şifre',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        InkWell(
                          onTap: () =>
                              setState(() => _rememberMe = !_rememberMe),
                          borderRadius: BorderRadius.circular(8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: Checkbox(
                                  value: _rememberMe,
                                  onChanged: (v) => setState(
                                    () => _rememberMe = v ?? false,
                                  ),
                                  activeColor: AppTheme.iceBlue,
                                  checkColor: AppTheme.deepInk,
                                  side: const BorderSide(
                                    color: AppTheme.borderNavy,
                                    width: 1.5,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Beni Hatırla',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _showForgotPasswordDialog,
                          child: const Text('Şifremi Unuttum'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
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
                          : const Text('Giriş Yap'),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('Henüz hesabınız yok mu?'),
                        TextButton(
                          onPressed: () => context.go('/register'),
                          child: const Text('Kayıt Ol'),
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
