import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/widgets/common.dart';

void main() {
  test('date summary uses a readable range', () {
    expect(DateFilterBar.summary(null, null), 'All dates');
    expect(
      DateFilterBar.summary(DateTime(2026, 12, 12), DateTime(2026, 12, 12)),
      '12 Dec 2026',
    );
    expect(
      DateFilterBar.summary(DateTime(2026, 12, 1), DateTime(2026, 12, 12)),
      '1–12 Dec 2026',
    );
    expect(
      DateFilterBar.summary(DateTime(2026, 11, 28), DateTime(2026, 12, 4)),
      '28 Nov – 4 Dec 2026',
    );
    expect(
      DateFilterBar.summary(DateTime(2026, 12, 1), null),
      'From 1 Dec 2026',
    );
    expect(
      DateFilterBar.isOrdered(DateTime(2026, 12, 12), DateTime(2026, 12, 1)),
      isFalse,
    );
    expect(
      DateFilterBar.isOrdered(DateTime(2026, 12, 1), DateTime(2026, 12, 12)),
      isTrue,
    );
  });

  Future<void> pumpFilter(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    DateTime? start;
    DateTime? end;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return DateFilterBar(
                start: start,
                end: end,
                onChanged: (nextStart, nextEnd) {
                  setState(() {
                    start = nextStart;
                    end = nextEnd;
                  });
                },
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('date filter stays readable on a phone', (tester) async {
    await pumpFilter(tester, const Size(375, 812));
    expect(tester.takeException(), isNull);
    expect(find.text('Showing'), findsOneWidget);
    expect(find.text('All dates'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Custom'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    final today = AppDates.dateOnly(DateTime.now());
    expect(find.text(DateFilterBar.summary(today, today)), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Clear date filter'));
    await tester.pumpAndSettle();
    expect(find.text('All dates'), findsOneWidget);
  });

  testWidgets('custom date search explains the fields', (tester) async {
    await pumpFilter(tester, const Size(1200, 800));
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('Search by date'), findsOneWidget);
    expect(find.text('From'), findsOneWidget);
    expect(find.text('To'), findsOneWidget);
    expect(find.text('Any date'), findsNWidgets(2));
    expect(find.text('Search'), findsOneWidget);

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Search by date'), findsNothing);
    expect(find.text('All dates'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
