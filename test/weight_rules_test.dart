import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/utils/weight_rules.dart';

void main() {
  test('stored-on date older than 90 days is blocked', () {
    final today = DateTime(2026, 12, 11);
    final oldest = today.subtract(const Duration(days: 90));
    expect(storedOnDateTooOld(oldest, today), isFalse);
    expect(
      storedOnDateTooOld(oldest.subtract(const Duration(days: 1)), today),
      isTrue,
    );
  });

  test('only unticked e-waste is saved as Fail', () {
    expect(
      weightResult(stream: 'E-Waste', none: false, ewasteDryPoint: false),
      'Fail',
    );
    expect(
      weightResult(stream: 'E-Waste', none: false, ewasteDryPoint: true),
      'Pass',
    );
    expect(
      weightResult(stream: 'E-Waste', none: true, ewasteDryPoint: false),
      'Pass',
    );
    expect(
      weightResult(stream: 'Wet', none: false, ewasteDryPoint: false),
      'Pass',
    );
    expect(
      weightResult(stream: 'Hazardous', none: false, ewasteDryPoint: false),
      'Pass',
    );
    expect(
      weightResult(stream: 'Dry', none: true, ewasteDryPoint: false),
      'Pass',
    );
  });

  test('stream names and colors match the field list', () {
    expect(WasteStreams.all.map((stream) => stream.name).toList(), [
      'Wet',
      'Dry',
      'Sanitary',
      'Special Care',
      'Hazardous',
      'E-Waste',
      'Scrap',
    ]);
    expect(WasteStreams.byName('Wet').color, const Color(0xFF1E88E5));
    expect(WasteStreams.byName('Dry').color, const Color(0xFFF9A825));
    expect(WasteStreams.byName('Sanitary').color, const Color(0xFF8E24AA));
    expect(WasteStreams.byName('Special Care').color, const Color(0xFF00897B));
    expect(WasteStreams.byName('Hazardous').color, const Color(0xFFE53935));
    expect(WasteStreams.byName('E-Waste').color, const Color(0xFFFB8C00));
    expect(WasteStreams.byName('Scrap').color, const Color(0xFF6D4C41));
    expect(WasteStreams.usual.every((stream) => !stream.extra), isTrue);
    expect(WasteStreams.extras.every((stream) => stream.extra), isTrue);
  });

  test('times use hh:mm AM/PM and dates use yyyy-MM-dd', () {
    final morning = DateTime(2026, 12, 11, 8, 5);
    final evening = DateTime(2026, 12, 11, 17, 15);
    expect(AppDates.day(morning), '2026-12-11');
    expect(AppDates.time(morning), '08:05 AM');
    expect(AppDates.time(evening), '05:15 PM');
    expect(AppDates.time(DateTime(2026, 12, 11, 0, 0)), '12:00 AM');
    expect(AppDates.time(DateTime(2026, 12, 11, 12, 0)), '12:00 PM');
  });
}
