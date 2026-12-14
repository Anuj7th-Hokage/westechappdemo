import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/screens/auth/login_screen.dart';
import 'package:wastech_field/screens/splash_screen.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/widgets/common.dart';
import 'package:wastech_field/widgets/stream_dot.dart';

void main() {
  Future<void> pumpLogin(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => SessionController(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Demo login'), findsOneWidget);
  }

  testWidgets('login screen shows three demo accounts on a phone', (tester) async {
    await pumpLogin(tester, const Size(375, 812));
    await tester.tap(find.byKey(const Key('demo-account')));
    await tester.pumpAndSettle();
    expect(find.text('Ravi Kumar · Supervisor'), findsOneWidget);
    expect(find.text('Anil Reddy · Handler'), findsOneWidget);
    expect(find.text('Suresh Patel · Handler'), findsOneWidget);
    expect(find.textContaining('Lakshmi'), findsNothing);
  });

  testWidgets('login screen shows on a wide screen', (tester) async {
    await pumpLogin(tester, const Size(1200, 800));
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Demo login'), findsOneWidget);
  });

  testWidgets('segregation line shows Not recorded without an entry', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SegregationLine(stream: 'Wet', entry: null)),
      ),
    );

    expect(find.text('Wet'), findsOneWidget);
    expect(find.text('Not recorded'), findsOneWidget);
    expect(find.text('Raise inspection'), findsNothing);
  });

  testWidgets('splash screen stays readable on a phone and a wide screen', (
    tester,
  ) async {
    for (final size in [const Size(375, 812), const Size(1200, 800)]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light(), home: const SplashView()),
      );
      expect(find.text('Wastech'), findsOneWidget);
      expect(find.text('Shift, routes, and bin work'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('app logo paints without throwing', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AppLogo(size: 48))),
    );
    expect(tester.takeException(), isNull);
  });
}
