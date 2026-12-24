import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Inline alert banner rendered beneath screen titles.
/// Automatically hides itself after [duration] (default 4 seconds) and also
/// clears immediately when the parent removes the message.
class AuthAlertBanner extends StatefulWidget {
  const AuthAlertBanner({
    super.key,
    required this.message,
    this.isSuccess = false,
    this.duration = const Duration(seconds: 4),
    this.onDismissed,
  });

  final String message;
  final bool isSuccess;
  final Duration duration;
  final VoidCallback? onDismissed;

  @override
  State<AuthAlertBanner> createState() => _AuthAlertBannerState();
}

class _AuthAlertBannerState extends State<AuthAlertBanner> {
  Timer? _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant AuthAlertBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message != widget.message ||
        oldWidget.isSuccess != widget.isSuccess) {
      setState(() => _visible = true);
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(widget.duration, () {
      if (!mounted) return;
      setState(() => _visible = false);
      widget.onDismissed?.call();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = widget.isSuccess ? AppTheme.skyAccent : AppTheme.errorRed;
    final textColor = widget.isSuccess
        ? (isDark ? const Color(0xFFE0F2FE) : const Color(0xFF0C4A6E))
        : (isDark ? const Color(0xFFFECACA) : const Color(0xFF991B1B));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: isDark ? 0.14 : 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.65),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            widget.isSuccess
                ? Icons.check_circle_outline_rounded
                : Icons.error_outline_rounded,
            color: accentColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: textColor,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
