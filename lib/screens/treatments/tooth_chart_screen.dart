import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_providers.dart';
import '../../widgets/odontogram_widget.dart';

/// S13 — Standalone FDI Tooth Chart Screen (pushed from Home's Diş Şemam card)
class ToothChartScreen extends ConsumerWidget {
  const ToothChartScreen({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chartAsync = ref.watch(toothChartProvider(patientId));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final hPad = width >= 720 ? 28.0 : 16.0;

    return Scaffold(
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
        title: const Text('Diş Şemam'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(toothChartProvider(patientId)),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(hPad, 22, hPad, 28),
          child: chartAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => Center(
              child: Column(
                children: [
                  Text(
                    err.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFFECACA)),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () =>
                        ref.invalidate(toothChartProvider(patientId)),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Tekrar Dene'),
                  ),
                ],
              ),
            ),
            data: (records) => OdontogramWidget(records: records),
          ),
        ),
      ),
    );
  }
}
