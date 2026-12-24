import 'package:dentaplan/core/theme/app_theme.dart';
import 'package:dentaplan/models/models.dart';
import 'package:dentaplan/screens/auth/login_screen.dart';
import 'package:dentaplan/widgets/auth_alert_banner.dart';
import 'package:dentaplan/widgets/odontogram_widget.dart';
import 'package:dentaplan/widgets/status_badge.dart';
import 'package:dentaplan/widgets/tooth_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrapWithTheme(Widget child, {ThemeData? theme}) {
  return ProviderScope(
    child: MaterialApp(
      theme: theme ?? AppTheme.dark(),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('ToothLogo renders cleanly in dark and light themes',
      (tester) async {
    await tester.pumpWidget(_wrapWithTheme(const Center(child: ToothLogo())));
    expect(find.byType(ToothLogo), findsOneWidget);

    await tester.pumpWidget(
      _wrapWithTheme(
        const Center(child: ToothLogo(size: 54)),
        theme: AppTheme.light(),
      ),
    );
    expect(find.byType(ToothLogo), findsOneWidget);
  });

  testWidgets('AuthAlertBanner displays message and auto-dismisses',
      (tester) async {
    var dismissed = false;
    await tester.pumpWidget(
      _wrapWithTheme(
        Center(
          child: AuthAlertBanner(
            message: 'Test uyarı mesajı',
            duration: const Duration(seconds: 2),
            onDismissed: () => dismissed = true,
          ),
        ),
      ),
    );

    expect(find.text('Test uyarı mesajı'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(dismissed, isTrue);
    expect(find.text('Test uyarı mesajı'), findsNothing);
  });

  testWidgets('StatusBadge renders Turkish status text', (tester) async {
    await tester.pumpWidget(
      _wrapWithTheme(
        const Center(
          child: StatusBadge(label: 'Onaylandı', color: Color(0xFF22C55E)),
        ),
      ),
    );
    expect(find.text('Onaylandı'), findsOneWidget);
  });

  testWidgets('OdontogramWidget renders all 32 FDI teeth on mobile width',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    int? tappedTooth;
    await tester.pumpWidget(
      _wrapWithTheme(
        SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: OdontogramWidget(
            records: const {
              16: ToothRecord(
                patientId: 'p-1',
                toothNumber: 16,
                status: ToothStatus.filling,
              ),
              36: ToothRecord(
                patientId: 'p-1',
                toothNumber: 36,
                status: ToothStatus.planned,
              ),
            },
            onToothTap: (tooth) => tappedTooth = tooth,
          ),
        ),
      ),
    );

    expect(find.text('16'), findsOneWidget);
    expect(find.text('36'), findsOneWidget);
    expect(find.text('48'), findsOneWidget);

    await tester.tap(find.text('16'));
    await tester.pump();
    expect(tappedTooth, 16);
  });

  testWidgets('LoginScreen renders fields and validates empty submit',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DentaPlan'), findsOneWidget);
    expect(find.text('Beni Hatırla'), findsOneWidget);
    expect(find.text('Şifremi Unuttum'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsOneWidget);

    await tester.tap(find.text('Giriş Yap'));
    await tester.pump();
    expect(find.text('E-posta adresi zorunludur.'), findsOneWidget);
    expect(find.text('Şifre zorunludur.'), findsOneWidget);
  });
}
