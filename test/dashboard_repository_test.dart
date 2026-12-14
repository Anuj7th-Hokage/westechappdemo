import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/dashboard_repository.dart';
import 'package:wastech_field/utils/app_dates.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final directory =
        await Directory.systemTemp.createTemp('dashboard_repository_test_');
    addTearDown(() => directory.delete(recursive: true));
    await databaseFactory.setDatabasesPath(directory.path);
    await DatabaseHelper.instance.database;
  });

  test('today cleaning routes exclude yesterday and tomorrow', () async {
    final db = await DatabaseHelper.instance.database;
    final supervisorRow = (await db.query(
      'users',
      where: 'username = ?',
      whereArgs: ['supervisor'],
    )).single;
    final user = AppUser.fromMap(supervisorRow);
    final today = AppDates.day(DateTime.now());

    final summary = await DashboardRepository().load(user);

    expect(summary.todayTasks, isNotEmpty);
    for (final task in summary.todayTasks) {
      expect(task.taskDate, today);
    }
    final ids = summary.todayTasks.map((task) => task.id).toSet();
    expect(ids.contains(5), isFalse, reason: 'yesterday yard close');
    expect(ids.contains(7), isFalse, reason: 'tomorrow terminal');
    expect(ids.contains(8), isFalse, reason: 'tomorrow cargo');
    expect(ids.contains(9), isFalse, reason: 'tomorrow yard');
  });
}