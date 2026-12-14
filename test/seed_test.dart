import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/db/seed.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/utils/app_dates.dart';
import 'package:wastech_field/widgets/common.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('first launch seeds every screen and does not seed twice', () async {
    final db = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 4,
        onCreate: (db, version) async {
          await DatabaseHelper.createSchema(db);
        },
        onOpen: (db) async {
          await seedIfNeeded(db);
        },
      ),
    );

    final today = AppDates.day(DateTime.now());
    final users = await db.query('users', orderBy: 'id');
    expect(users.length, 3);
    expect(users.first['username'], 'supervisor');
    expect(users.first['role'], 'supervisor');
    expect(users.first['name'], 'Ravi Kumar');
    expect(users[1]['username'], 'handler3');
    expect(users[1]['name'], 'Anil Reddy');
    expect(users[1]['role'], 'handler');
    expect(users[2]['username'], 'handler1');
    expect(users[2]['name'], 'Suresh Patel');
    expect(users[2]['role'], 'handler');
    expect(users.every((user) => user['password'] == '1234'), isTrue);

    final sites = await db.query('sites');
    expect(sites.map((site) => site['name']).toSet(), {
      'Main Gate',
      'Waste Yard',
    });
    expect(
      sites.every((site) => (site['radius_meters'] as num) == 500),
      isTrue,
    );

    final bins = await db.query('bins');
    expect(bins.length, 16);
    expect(bins.map((bin) => bin['stream']).toSet(), {
      'Wet',
      'Dry',
      'Sanitary',
      'Special Care',
      'Hazardous',
      'E-Waste',
      'Scrap',
    });
    final offline = await db.query(
      'bins',
      where: 'has_sensor = 1 AND sensor_status = ?',
      whereArgs: ['Offline'],
    );
    expect(offline.length, 2);

    expect((await db.query('routes')).length, 3);
    expect((await db.query('route_stops')).length, 16);

    final pendingAlerts = await db.query(
      'bin_alerts',
      where: 'status = ?',
      whereArgs: ['Pending'],
    );
    expect(pendingAlerts.length, greaterThan(1));
    expect(pendingAlerts.length, 2);
    final emptiedWeight = await db.query(
      'weight_entries',
      where: 'source = ? AND stream = ?',
      whereArgs: ['bin_alert', 'Dry'],
    );
    expect(emptiedWeight.single['result'], 'Pass');
    expect((emptiedWeight.single['kilograms'] as num).toDouble(), 31.2);

    final tasks = await db.query('tasks');
    for (final task in tasks) {
      final streams = await db.query(
        'task_streams',
        where: 'task_id = ?',
        whereArgs: [task['id']],
        orderBy: 'sort_order',
      );
      expect(streams, isNotEmpty);
    }

    final hazardousPending = await db.rawQuery('''
      SELECT t.id FROM tasks t
      JOIN task_streams s ON s.task_id = t.id
      WHERE t.status = 0 AND s.stream = 'Hazardous'
    ''');
    expect(hazardousPending, isNotEmpty);

    final todayPending = await db.query(
      'tasks',
      where: 'status = 0 AND task_date = ?',
      whereArgs: [today],
    );
    expect(todayPending.length, greaterThanOrEqualTo(3));
    for (final row in todayPending) {
      final view = TaskView.fromMap({
        ...row,
        'route_name': 'Route',
        'route_shift': '',
        'driver_name': 'Driver',
        'handler1_name': 'Handler',
      });
      expect(
        routeTaskNotes(view),
        isNotEmpty,
        reason: 'route cards need description or remarks for task ${row['id']}',
      );
    }

    final tomorrow = AppDates.day(
      AppDates.dateOnly(DateTime.now()).add(const Duration(days: 1)),
    );
    final tomorrowPending = await db.query(
      'tasks',
      where: 'status = 0 AND task_date = ?',
      whereArgs: [tomorrow],
    );
    expect(tomorrowPending.length, 3);

    final handler3Pending = await db.rawQuery('''
      SELECT id FROM tasks
      WHERE status = 0 AND (driver_id = 2 OR handler1_id = 2 OR handler2_id = 2 OR handler3_id = 2)
    ''');
    final handler1Pending = await db.rawQuery('''
      SELECT id FROM tasks
      WHERE status = 0 AND (driver_id = 3 OR handler1_id = 3 OR handler2_id = 3 OR handler3_id = 3)
    ''');
    expect(handler3Pending, isNotEmpty);
    expect(handler1Pending, isNotEmpty);

    final completed = await db.query('tasks', where: 'status = 1');
    expect(completed, isNotEmpty);
    expect(completed.any((task) => task['task_date'] == today), isTrue);

    final fail = await db.query(
      'weight_entries',
      where: 'stream = ? AND result = ?',
      whereArgs: ['Dry', 'Fail'],
    );
    expect((fail.single['kilograms'] as num).toDouble(), 9.8);
    expect(fail.single['entry_mode'], 'kilograms');
    expect(fail.single['photo_path'], isNotNull);

    final wet = await db.query(
      'weight_entries',
      where: 'stream = ? AND kilograms = ?',
      whereArgs: ['Wet', 42.5],
    );
    expect(wet, isNotEmpty);
    final scrap = await db.query(
      'weight_entries',
      where: 'stream = ? AND kilograms = ?',
      whereArgs: ['Scrap', 55],
    );
    expect(scrap.single['scrap_material'], 'Metal');

    final openInspection = await db.query(
      'inspections',
      where: 'status = ?',
      whereArgs: ['Pending'],
    );
    expect(openInspection.length, 2);
    expect(openInspection.every((row) => row['driver_id'] == 2), isTrue);
    expect(openInspection.every((row) => row['handler1_id'] == 3), isTrue);
    expect(
      (await db.query(
        'inspections',
        where: 'status = ?',
        whereArgs: ['Closed'],
      )),
      isNotEmpty,
    );

    final todayAttendance = await db.query(
      'attendance',
      where: 'date = ?',
      whereArgs: [today],
    );
    expect(todayAttendance, isEmpty);
    expect(await db.query('attendance', where: 'time_out IS NULL'), isNotEmpty);
    expect(
      (await db.query('selected_staff')).map((row) => row['user_id']).toSet(),
      {2, 3},
    );

    await seedIfNeeded(db);
    expect((await db.query('users')).length, 3);

    await db.close();
  });
}
