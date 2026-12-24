import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/app_providers.dart';
import '../../widgets/denta_app_bar.dart';
import '../../widgets/odontogram_widget.dart';

/// S13 — Standalone FDI Tooth Chart Screen (pushed from Home's Diş Şemam card)
class ToothChartScreen extends ConsumerWidget {
  const ToothChartScreen({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chartAsync = ref.watch(toothChartProvider(patientId));
    final width = MediaQuery.sizeOf(context).width;
    final hPad = width >= 720 ? 28.0 : 16.0;

    return Scaffold(
      appBar: const DentaAppBar(titleText: 'Diş Şemam'),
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
