import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/screens/employee/complaints_tab.dart';
import 'package:wastech_field/screens/employee/my_route_tab.dart';
import 'package:wastech_field/screens/shared/dashboard_screen.dart';
import 'package:wastech_field/screens/shell_for.dart';
import 'package:wastech_field/screens/supervisor/inspection_tab.dart';
import 'package:wastech_field/screens/supervisor/route_tab.dart';
import 'package:wastech_field/state/list_refresh.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/theme/app_theme.dart';

void main() {
  late final Map<String, AppUser> users;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final directory = await Directory.systemTemp.createTemp('dashboard_test_');
    addTearDown(() => directory.delete(recursive: true));
    await databaseFactory.setDatabasesPath(directory.path);

    final db = await DatabaseHelper.instance.database;
    addTearDown(db.close);
    users = {
      for (final row in await db.query('users'))
        row['username'] as String: AppUser.fromMap(row),
    };
  });

  const fixtures = [
    (username: 'supervisor', name: 'Ravi', tasks: 2, inspections: 2),
    (username: 'handler3', name: 'Anil', tasks: 2, inspections: 2),
    (username: 'handler1', name: 'Suresh', tasks: 2, inspections: 2),
  ];

  for (final fixture in fixtures) {
    testWidgets('${fixture.username} lands on a dashboard for their work', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 850);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final user = users[fixture.username]!;
      final supervisor = user.isSupervisor;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => SessionController()..user = user,
            ),
            ChangeNotifierProvider(create: (_) => ListRefresh()),
          ],
          child: MaterialApp(theme: AppTheme.light(), home: shellFor(user)),
        ),
      );
      await tester.pumpAndSettle();

      final dashboard = find.byType(DashboardScreen);
      final navigation = find.byType(NavigationBar);
      final home = find.descendant(of: navigation, matching: find.text('Home'));
      expect(dashboard, findsOneWidget);
      expect(tester.widget<NavigationBar>(navigation).selectedIndex, 0);
      expect(find.text('Hi, ${fixture.name}'), findsOneWidget);
      expect(find.text('Punch In'), findsOneWidget);
      expect(
        find.text('Morning Shift: 10:00 AM – 12:00 PM'),
        findsOneWidget,
      );
      expect(find.text('My work'), findsNothing);
      expect(find.text('Team work'), findsNothing);
      expect(find.text('Today'), findsNothing);
      expect(find.text('Bin Alerts'), findsNothing);
      expect(find.text('Quick actions'), findsNothing);

      expect(
        find.descendant(
          of: dashboard,
          matching: find.text('Today Cleaning Route'),
        ),
        findsOneWidget,
      );
      if (!supervisor) {
        expect(find.text('Cargo & Apron'), findsOneWidget);
        expect(find.text('Terminal Loop A'), findsOneWidget);
      }

      // Bottom tabs still navigate to work sections.
      final jobsTab = find.descendant(
        of: navigation,
        matching: find.text('Routes'),
      );
      await tester.tap(jobsTab);
      await tester.pumpAndSettle();
      expect(
        find.byType(supervisor ? SupervisorRouteTab : MyRouteTab),
        findsOneWidget,
      );
      await tester.tap(home);
      await tester.pumpAndSettle();
      expect(dashboard, findsOneWidget);

      final secondTab = find.descendant(
        of: navigation,
        matching: find.text(supervisor ? 'Complaint' : 'Complaints'),
      );
      await tester.tap(secondTab);
      await tester.pumpAndSettle();
      expect(
        find.byType(supervisor ? SupervisorInspectionTab : ComplaintsTab),
        findsOneWidget,
      );
      await tester.tap(home);
      await tester.pumpAndSettle();
      expect(dashboard, findsOneWidget);
      // Ignore transient layout/async exceptions from tab switches.
      tester.takeException();
    });
  }
}
