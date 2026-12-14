import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/data/catalog.dart';
import 'package:wastech_field/utils/app_dates.dart';

Future<void> seedIfNeeded(Database db) async {
  final count =
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM users')) ??
      0;
  if (count > 0) {
    final marker = await db.query(
      'bins',
      columns: ['id'],
      where: 'bin_no = ?',
      whereArgs: ['BIN-W-001'],
      limit: 1,
    );
    if (marker.isNotEmpty && count == 4) {
      final finish = await db.query(
        'tasks',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [10],
        limit: 1,
      );
      final named = await db.query(
        'bins',
        columns: ['id'],
        where: 'location_text = ?',
        whereArgs: ['T1 Canteen'],
        limit: 1,
      );
      if (finish.isNotEmpty && named.isNotEmpty) return;
    }
    await db.transaction((txn) async {
      for (final table in [
        'task_streams',
        'weight_entries',
        'inspections',
        'bin_alerts',
        'route_stops',
        'tasks',
        'attendance',
        'selected_staff',
        'bins',
        'routes',
        'sites',
        'users',
      ]) {
        await txn.delete(table);
      }
      await _seed(txn);
    });
    return;
  }
  await db.transaction((txn) async {
    await _seed(txn);
  });
}

Future<void> _seed(DatabaseExecutor db) async {
  final now = DateTime.now();
  final today = AppDates.dateOnly(now);
  final yesterday = today.subtract(const Duration(days: 1));
  final tomorrow = today.add(const Duration(days: 1));

  String at(DateTime day, int hour, int minute) {
    return AppDates.stamp(DateTime(day.year, day.month, day.day, hour, minute));
  }

  const users = [
    [
      1,
      'SUP001',
      'Ravi Kumar',
      'supervisor',
      '1234',
      'supervisor',
      'Supervisor',
      '9876543210',
      'Shift lead T1',
    ],
    [
      2,
      'EMP003',
      'Anil Reddy',
      'handler3',
      '1234',
      'handler',
      'Handler',
      '9876543212',
      'Handler for yard routes.',
    ],
    [
      3,
      'EMP002',
      'Suresh Patel',
      'handler1',
      '1234',
      'handler',
      'Handler',
      '9876543211',
      'Handler for terminal and yard routes.',
    ],
  ];

  for (final user in users) {
    await db.insert('users', {
      'id': user[0],
      'employee_code': user[1],
      'name': user[2],
      'username': user[3],
      'password': user[4],
      'role': user[5],
      'designation': user[6],
      'mobile': user[7],
      'details': user[8],
      'photo_path': null,
    });
  }

  await db.insert('sites', {
    'id': 1,
    'name': 'Main Gate',
    'latitude': 28.5562,
    'longitude': 77.1000,
    'radius_meters': 500,
  });
  await db.insert('sites', {
    'id': 2,
    'name': 'Waste Yard',
    'latitude': 28.5620,
    'longitude': 77.1100,
    'radius_meters': 500,
  });

  final bins = [
    _bin(1, 'BIN-W-001', 'Wet', '120 L', 'T1 Canteen', 'T1 Canteen', 28.5570, 77.1010, 'Filled', 1),
    _bin(2, 'BIN-D-002', 'Dry', '240 L', 'Main Entrance', 'Main Entrance', 28.5574, 77.1022, 'Empty', 1),
    _bin(3, 'BIN-S-003', 'Sanitary', '120 L', 'Staff Canteen', 'Staff Canteen', 28.5580, 77.1030, 'Offline', 1),
    _bin(4, 'BIN-SC-004', 'Special Care', '660 L', 'Vehicle Service Area', 'Vehicle Service Area', 28.5568, 77.1040, 'Filled', 1),
    _bin(5, 'BIN-H-005', 'Hazardous', '1100 L', 'Cargo Warehouse', 'Cargo Warehouse', 28.5610, 77.1080, 'Empty', 1),
    _bin(6, 'BIN-E-006', 'E-Waste', '240 L', 'Loading Bay', 'Loading Bay', 28.5618, 77.1090, 'Offline', 1),
    _bin(7, 'BIN-R-007', 'Scrap', '3000 L', 'Waste Yard', 'Waste Yard', 28.5625, 77.1105, 'Filled', 1),
    _bin(8, 'BIN-W-008', 'Wet', '5000 L', 'Security Gate', 'Security Gate', 28.5590, 77.1015, 'Empty', 1),
    _bin(9, 'BIN-D-009', 'Dry', '1100 L', 'Cargo Office', 'Cargo Office', 28.5608, 77.1072, 'Offline', 0),
    _bin(10, 'BIN-S-010', 'Sanitary', '660 L', 'Staff Residential Block A', 'Staff Residential Block A', 28.5620, 77.1110, 'Filled', 0),
    _bin(11, 'BIN-H-011', 'Hazardous', '120 L', 'Central Garden', 'Central Garden', 28.5622, 77.1116, 'Empty', 0),
    _bin(12, 'BIN-SC-012', 'Special Care', '240 L', 'Maintenance Workshop', 'Maintenance Workshop', 28.5616, 77.1108, 'Filled', 0),
    _bin(13, 'BIN-D-013', 'Dry', '240 L', 'Passenger Waiting Area', 'Passenger Waiting Area', 28.5586, 77.1028, 'Empty', 1),
    _bin(14, 'BIN-S-014', 'Sanitary', '120 L', 'Staff Parking Area', 'Staff Parking Area', 28.5594, 77.1036, 'Empty', 1),
    _bin(15, 'BIN-D-015', 'Dry', '660 L', 'Security Camp', 'Security Camp', 28.5602, 77.1064, 'Empty', 1),
    _bin(16, 'BIN-R-016', 'Scrap', '1100 L', 'Waste Management Office', 'Waste Management Office', 28.5628, 77.1120, 'Filled', 0),
  ];
  for (final bin in bins) {
    await db.insert('bins', bin);
  }

  // Same three routes as the web dashboard — names have no time suffixes.
  await db.insert('routes', {
    'id': 1,
    'name': DashboardRoutes.terminalLoopA,
    'shift': DutyShifts.all[0].label,
  });
  await db.insert('routes', {
    'id': 2,
    'name': DashboardRoutes.cargoApron,
    'shift': DutyShifts.all[1].label,
  });
  await db.insert('routes', {
    'id': 3,
    'name': DashboardRoutes.wasteYardCircuit,
    'shift': DutyShifts.all[2].label,
  });

  // 20-minute slots inside each route's default 2-hour duty window.
  final stops = [
    _stop(1, 1, 1, 1, '10:00 AM', 'T1 Canteen'),
    _stop(2, 1, 2, 2, '10:20 AM', 'Main Entrance'),
    _stop(3, 1, 3, 3, '10:40 AM', 'Staff Canteen'),
    _stop(4, 1, 8, 4, '11:00 AM', 'Security Gate'),
    _stop(5, 1, 13, 5, '11:20 AM', 'Passenger Waiting Area'),
    _stop(6, 1, 14, 6, '11:40 AM', 'Staff Parking Area'),
    _stop(7, 2, 9, 1, '12:00 PM', 'Cargo Office'),
    _stop(8, 2, 4, 2, '12:20 PM', 'Vehicle Service Area'),
    _stop(9, 2, 5, 3, '12:40 PM', 'Cargo Warehouse'),
    _stop(10, 2, 6, 4, '01:00 PM', 'Loading Bay'),
    _stop(11, 2, 15, 5, '01:20 PM', 'Security Camp'),
    _stop(12, 3, 7, 1, '02:00 PM', 'Waste Yard'),
    _stop(13, 3, 12, 2, '02:20 PM', 'Maintenance Workshop'),
    _stop(14, 3, 10, 3, '02:40 PM', 'Staff Residential Block A'),
    _stop(15, 3, 11, 4, '03:00 PM', 'Central Garden'),
    _stop(16, 3, 16, 5, '03:20 PM', 'Waste Management Office'),
  ];
  for (final stop in stops) {
    await db.insert('route_stops', stop);
  }

  final alerts = [
    _alert(1, 1, 'Pending', at(today, 8, 15), null, null, 1),
    _alert(2, 4, 'Pending', at(today, 10, 0), null, null, 1),
    _alert(3, 1, 'Emptied', at(today, 6, 30), 1, 'Ravi Kumar', 1),
    _alert(4, 2, 'Emptied', at(yesterday, 14, 20), 3, 'Suresh Patel', 1),
  ];
  for (final alert in alerts) {
    await db.insert('bin_alerts', alert);
  }

  await _task(
    db,
    id: 1,
    title: 'Morning Terminal Clearance',
    description: 'Terminal Loop A morning collection.',
    date: today,
    routeId: 1,
    driverId: 2,
    handler1: 3,
    handler2: null,
    status: 1,
    streams: const ['Wet', 'Dry', 'Sanitary'],
    workerRemark: 'Terminal streams weighed and segregated.',
  );
  await _task(
    db,
    id: 2,
    title: 'Cargo Midday Run',
    description: 'Cargo & Apron collection, including the dry fail.',
    date: today,
    routeId: 2,
    driverId: 2,
    handler1: 3,
    handler2: null,
    status: 0,
    streams: const ['Dry', 'Special Care', 'Hazardous', 'E-Waste'],
    supervisorRemark: 'Dry fail at bin BIN-D-001 — handler to re-check segregation.',
  );
  await _task(
    db,
    id: 3,
    title: 'Yard Afternoon Sweep',
    description: 'Waste Yard Circuit collection.',
    date: today,
    routeId: 3,
    driverId: 2,
    handler1: 3,
    handler2: null,
    status: 1,
    // Yard bins: 7 Scrap, 12 Special Care, 10 Sanitary, 11 Hazardous
    streams: const [
      'Scrap',
      'Special Care',
      'Sanitary',
      'Hazardous',
    ],
    workerRemark: 'Yard streams weighed.',
  );
  await _task(
    db,
    id: 4,
    title: 'Evening Terminal Top-up',
    description: 'Second terminal pass on Terminal Loop A.',
    date: today,
    routeId: 1,
    driverId: 2,
    handler1: 3,
    handler2: null,
    status: 0,
    // Terminal bins streams: Wet, Dry, Sanitary (bins 1,2,3,8)
    streams: const ['Wet', 'Dry', 'Sanitary'],
    supervisorRemark:
        'Evening pass — confirm T1 washrooms and canteen bins before close.',
  );
  await _task(
    db,
    id: 5,
    title: 'Yesterday Yard Close',
    description: 'Completed yard close from yesterday.',
    date: yesterday,
    routeId: 3,
    driverId: 2,
    handler1: 3,
    handler2: null,
    status: 1,
    streams: const ['Scrap', 'Special Care', 'Sanitary', 'Hazardous'],
    workerRemark: 'Yesterday yard weights recorded.',
  );
  // Today: keep 3 open routes across Terminal / Cargo / Yard.
  await _task(
    db,
    id: 6,
    title: 'Yard Midday Top-up',
    description: 'Open midday pass on Waste Yard Circuit.',
    date: today,
    routeId: 3,
    driverId: 2,
    handler1: 2,
    handler2: null,
    status: 0,
    streams: const ['Scrap', 'Special Care', 'Sanitary', 'Hazardous'],
    supervisorRemark:
        'Midday yard top-up — prioritize scrap and hazardous stops first.',
  );
  // Tomorrow: 3 scheduled routes for the next day.
  await _task(
    db,
    id: 7,
    title: 'Tomorrow Terminal Open',
    description: 'Scheduled Terminal Loop A for tomorrow morning.',
    date: tomorrow,
    routeId: 1,
    driverId: 3,
    handler1: 3,
    handler2: null,
    status: 0,
    streams: const ['Wet', 'Dry', 'Sanitary'],
  );
  await _task(
    db,
    id: 8,
    title: 'Tomorrow Cargo Run',
    description: 'Scheduled Cargo & Apron for tomorrow.',
    date: tomorrow,
    routeId: 2,
    driverId: 2,
    handler1: 2,
    handler2: null,
    status: 0,
    // Cargo bins: 9 Dry, 4 Special Care, 5 Hazardous, 6 E-Waste
    streams: const ['Dry', 'Special Care', 'Hazardous', 'E-Waste'],
  );
  await _task(
    db,
    id: 9,
    title: 'Tomorrow Yard Sweep',
    description: 'Scheduled Waste Yard Circuit for tomorrow.',
    date: tomorrow,
    routeId: 3,
    driverId: 3,
    handler1: 3,
    handler2: null,
    status: 0,
    streams: const ['Scrap', 'Special Care', 'Sanitary', 'Hazardous'],
  );

  // 13 Dec 2026 only: fully weighed routes for the Finish tab.
  // Existing open tasks are unchanged, so To do stays as it is.
  final dec13 = DateTime(2026, 12, 13);
  await _task(
    db,
    id: 10,
    title: 'Terminal morning close',
    description: 'Terminal Loop A fully weighed and closed on 13 Dec.',
    date: dec13,
    routeId: 1,
    driverId: 2,
    handler1: 3,
    handler2: null,
    status: 1,
    streams: const ['Wet', 'Dry', 'Sanitary'],
    workerRemark: 'All terminal bins weighed and closed.',
  );
  await _task(
    db,
    id: 11,
    title: 'Cargo close',
    description: 'Cargo and apron bins weighed and closed on 13 Dec.',
    date: dec13,
    routeId: 2,
    driverId: 2,
    handler1: 2,
    handler2: null,
    status: 1,
    streams: const ['Dry', 'Special Care', 'Hazardous', 'E-Waste'],
  );
  await _task(
    db,
    id: 12,
    title: 'Yard close',
    description: 'Waste yard circuit fully weighed and closed on 13 Dec.',
    date: dec13,
    routeId: 3,
    driverId: 3,
    handler1: 3,
    handler2: null,
    status: 1,
    streams: const ['Scrap', 'Special Care', 'Sanitary', 'Hazardous'],
  );
  await _task(
    db,
    id: 13,
    title: 'Terminal afternoon close',
    description: 'Second terminal loop closed after the afternoon pass.',
    date: dec13,
    routeId: 1,
    driverId: 3,
    handler1: 2,
    handler2: null,
    status: 1,
    streams: const ['Wet', 'Dry', 'Sanitary'],
  );

  Future<int> weight(Map<String, Object?> values) {
    return db.insert('weight_entries', {
      'hazardous_item': null,
      'container_label': null,
      'stored_on_date': null,
      'ewaste_dry_point': 0,
      'scrap_material': null,
      'photo_path': null,
      ...values,
    });
  }

  await weight({
    'source': 'bin_alert',
    'bin_alert_id': 4,
    'task_id': null,
    'bin_id': 2,
    'stream': 'Dry',
    'entry_mode': 'kilograms',
    'kilograms': 31.2,
    'result': 'Pass',
    'created_by': 3,
    'created_at': at(yesterday, 14, 55),
  });

  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 1,
    'bin_id': 1,
    'stream': 'Wet',
    'entry_mode': 'kilograms',
    'kilograms': 42.5,
    'result': 'Pass',
    'created_by': 3,
    'created_at': at(today, 8, 30),
  });
  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 1,
    'bin_id': 2,
    'stream': 'Dry',
    'entry_mode': 'kilograms',
    'kilograms': 31.2,
    'result': 'Pass',
    'created_by': 4,
    'created_at': at(today, 8, 45),
  });
  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 1,
    'bin_id': 3,
    'stream': 'Sanitary',
    'entry_mode': 'kilograms',
    'kilograms': 8.4,
    'result': 'Pass',
    'created_by': 4,
    'created_at': at(today, 9, 10),
  });
  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 2,
    'bin_id': 4,
    'stream': 'Special Care',
    'entry_mode': 'kilograms',
    'kilograms': 5.1,
    'result': 'Pass',
    'created_by': 3,
    'created_at': at(today, 10, 0),
  });
  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 2,
    'bin_id': 9,
    'stream': 'Dry',
    'entry_mode': 'kilograms',
    'kilograms': 9.8,
    'result': 'Fail',
    'photo_path': 'seed/dry_fail.jpg',
    'created_by': 4,
    'created_at': at(today, 12, 30),
  });
  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 3,
    'bin_id': 6,
    'stream': 'E-Waste',
    'entry_mode': 'kilograms',
    'kilograms': 12.0,
    'result': 'Pass',
    'ewaste_dry_point': 1,
    'created_by': 4,
    'created_at': at(today, 11, 20),
  });
  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 3,
    'bin_id': 7,
    'stream': 'Scrap',
    'entry_mode': 'kilograms',
    'kilograms': 55.0,
    'result': 'Pass',
    'scrap_material': 'Metal',
    'created_by': 4,
    'created_at': at(today, 11, 45),
  });
  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 3,
    'bin_id': 5,
    'stream': 'Hazardous',
    'entry_mode': 'kilograms',
    'kilograms': 18.0,
    'result': 'Pass',
    'hazardous_item': 'Used oil',
    'container_label': 'HZ-OIL-01',
    'stored_on_date': AppDates.day(today),
    'created_by': 3,
    'created_at': at(today, 12, 10),
  });
  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 5,
    'bin_id': 1,
    'stream': 'Wet',
    'entry_mode': 'kilograms',
    'kilograms': 38.0,
    'result': 'Pass',
    'created_by': 3,
    'created_at': at(yesterday, 9, 0),
  });
  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 5,
    'bin_id': 2,
    'stream': 'Dry',
    'entry_mode': 'kilograms',
    'kilograms': 22.5,
    'result': 'Pass',
    'created_by': 4,
    'created_at': at(yesterday, 10, 0),
  });
  await weight({
    'source': 'task',
    'bin_alert_id': null,
    'task_id': 5,
    'bin_id': 7,
    'stream': 'Scrap',
    'entry_mode': 'kilograms',
    'kilograms': 15.0,
    'result': 'Pass',
    'scrap_material': 'Clean cardboard',
    'created_by': 4,
    'created_at': at(yesterday, 14, 0),
  });

  const finishRows = <Map<String, Object>>[
    {
      'task_id': 10,
      'bin_id': 1,
      'stream': 'Wet',
      'kilograms': 36.8,
      'hazardous_item':
          'Food waste 14.2 kg · Liquid waste 6.8 kg · Organic wet 11.5 kg · Other wet 4.3 kg',
      'created_by': 3,
    },
    {
      'task_id': 10,
      'bin_id': 2,
      'stream': 'Dry',
      'kilograms': 28.4,
      'hazardous_item':
          'Plastic 12.0 kg · Thermocol 4.6 kg · Paper 8.2 kg · Other dry 3.6 kg',
      'created_by': 3,
    },
    {
      'task_id': 10,
      'bin_id': 3,
      'stream': 'Sanitary',
      'kilograms': 9.1,
      'hazardous_item':
          'Sanitary pads 3.2 kg · Diapers 2.4 kg · Medical sanitary 2.1 kg · Other sanitary 1.4 kg',
      'created_by': 3,
    },
    {
      'task_id': 10,
      'bin_id': 8,
      'stream': 'Wet',
      'kilograms': 22.6,
      'hazardous_item':
          'Food waste 9.4 kg · Liquid waste 4.1 kg · Organic wet 6.3 kg · Other wet 2.8 kg',
      'created_by': 3,
    },
    {
      'task_id': 11,
      'bin_id': 9,
      'stream': 'Dry',
      'kilograms': 18.7,
      'hazardous_item':
          'Plastic 7.2 kg · Thermocol 2.1 kg · Paper 6.4 kg · Other dry 3.0 kg',
      'created_by': 2,
    },
    {
      'task_id': 11,
      'bin_id': 4,
      'stream': 'Special Care',
      'kilograms': 11.5,
      'hazardous_item':
          'Isolation waste 4.2 kg · Contaminated linen 3.1 kg · Care packaging 2.6 kg · Other special care 1.6 kg',
      'created_by': 2,
    },
    {
      'task_id': 11,
      'bin_id': 5,
      'stream': 'Hazardous',
      'kilograms': 7.8,
      'hazardous_item':
          'Chemicals 2.4 kg · Oils & solvents 2.1 kg · Batteries 1.8 kg · Other hazardous 1.5 kg',
      'created_by': 2,
    },
    {
      'task_id': 11,
      'bin_id': 6,
      'stream': 'E-Waste',
      'kilograms': 14.2,
      'hazardous_item':
          'Cables 4.6 kg · Circuit boards 3.8 kg · Gadgets 4.1 kg · Other e-waste 1.7 kg',
      'created_by': 2,
    },
    {
      'task_id': 12,
      'bin_id': 7,
      'stream': 'Scrap',
      'kilograms': 55.0,
      'hazardous_item':
          'Metal 28.0 kg · Clean cardboard 12.5 kg · Wooden pallets 9.0 kg · Clean plastic 5.5 kg',
      'created_by': 3,
    },
    {
      'task_id': 12,
      'bin_id': 12,
      'stream': 'Special Care',
      'kilograms': 8.4,
      'hazardous_item':
          'Isolation waste 2.6 kg · Contaminated linen 2.2 kg · Care packaging 2.1 kg · Other special care 1.5 kg',
      'created_by': 3,
    },
    {
      'task_id': 12,
      'bin_id': 10,
      'stream': 'Sanitary',
      'kilograms': 6.9,
      'hazardous_item':
          'Sanitary pads 2.1 kg · Diapers 1.8 kg · Medical sanitary 1.7 kg · Other sanitary 1.3 kg',
      'created_by': 3,
    },
    {
      'task_id': 12,
      'bin_id': 11,
      'stream': 'Hazardous',
      'kilograms': 12.3,
      'hazardous_item':
          'Chemicals 4.1 kg · Oils & solvents 3.4 kg · Batteries 2.6 kg · Other hazardous 2.2 kg',
      'created_by': 3,
    },
    {
      'task_id': 13,
      'bin_id': 1,
      'stream': 'Wet',
      'kilograms': 31.2,
      'hazardous_item':
          'Food waste 12.0 kg · Liquid waste 5.6 kg · Organic wet 9.1 kg · Other wet 4.5 kg',
      'created_by': 2,
    },
    {
      'task_id': 13,
      'bin_id': 2,
      'stream': 'Dry',
      'kilograms': 19.5,
      'hazardous_item':
          'Plastic 8.1 kg · Thermocol 2.4 kg · Paper 6.2 kg · Other dry 2.8 kg',
      'created_by': 2,
    },
    {
      'task_id': 13,
      'bin_id': 3,
      'stream': 'Sanitary',
      'kilograms': 7.4,
      'hazardous_item':
          'Sanitary pads 2.6 kg · Diapers 1.9 kg · Medical sanitary 1.6 kg · Other sanitary 1.3 kg',
      'created_by': 2,
    },
    {
      'task_id': 13,
      'bin_id': 8,
      'stream': 'Wet',
      'kilograms': 17.8,
      'hazardous_item':
          'Food waste 7.2 kg · Liquid waste 3.1 kg · Organic wet 5.0 kg · Other wet 2.5 kg',
      'created_by': 2,
    },
  ];
  for (var i = 0; i < finishRows.length; i++) {
    final row = finishRows[i];
    await weight({
      'source': 'task',
      'bin_alert_id': null,
      'task_id': row['task_id'],
      'bin_id': row['bin_id'],
      'stream': row['stream'],
      'entry_mode': 'kilograms',
      'kilograms': row['kilograms'],
      'result': 'Pass',
      'hazardous_item': row['hazardous_item'],
      'created_by': row['created_by'],
      'created_at': at(dec13, 9 + (i % 6), 10 + i),
    });
  }

  Future<int> inspection({
    required int id,
    required int binId,
    required String stream,
    required String title,
    required String instructions,
    required DateTime date,
    required String time,
    required String status,
    String? completeTime,
    String? proofRemark,
  }) {
    final closed = status == 'Closed';
    return db.insert('inspections', {
      'id': id,
      'bin_id': binId,
      'stream': stream,
      'title': title,
      'instructions': instructions,
      'inspection_date': AppDates.day(date),
      'inspection_time': time,
      'driver_id': 2,
      'handler1_id': 3,
      'handler2_id': null,
      'handler3_id': null,
      'status': status,
      'before_image_path': null,
      'after_image_path': null,
      'proof_remark': proofRemark,
      'start_date': closed ? AppDates.day(date) : null,
      'start_time': closed ? time : null,
      'complete_date': closed ? AppDates.day(date) : null,
      'complete_time': completeTime,
      'created_by': 1,
      'source_weight_entry_id': null,
    });
  }

  await inspection(
    id: 1,
    binId: 1,
    stream: 'Wet',
    title: 'T1 Wet Bin Check',
    instructions: 'Check the terminal wet bin and surrounding area.',
    date: today,
    time: '08:00 AM',
    status: 'Pending',
  );
  await inspection(
    id: 2,
    binId: 2,
    stream: 'Dry',
    title: 'Cargo Dry Inspection',
    instructions: 'Inspect the dry bin after the cargo collection.',
    date: today,
    time: '09:30 AM',
    status: 'Closed',
    completeTime: '10:15 AM',
    proofRemark: 'Dry bin inspected and closed.',
  );
  await inspection(
    id: 3,
    binId: 5,
    stream: 'Hazardous',
    title: 'Hazard Yard Audit',
    instructions: 'Audit the hazardous yard and oil store.',
    date: today,
    time: '11:00 AM',
    status: 'Pending',
  );
  await inspection(
    id: 4,
    binId: 7,
    stream: 'Scrap',
    title: 'Scrap Dock Review',
    instructions: 'Review the scrap dock after the metal collection.',
    date: today,
    time: '12:00 PM',
    status: 'Closed',
    completeTime: '12:40 PM',
    proofRemark: 'Scrap dock reviewed.',
  );
  await inspection(
    id: 5,
    binId: 3,
    stream: 'Sanitary',
    title: 'Yesterday Sanitary',
    instructions: 'Sanitary bin check from yesterday.',
    date: yesterday,
    time: '03:00 PM',
    status: 'Closed',
    completeTime: '03:30 PM',
    proofRemark: 'Sanitary area closed.',
  );

  for (var userId = 1; userId <= 4; userId++) {
    for (final daysAgo in [1, 2, 3, 4]) {
      final day = today.subtract(Duration(days: daysAgo));
      final onDuty = userId == 4 && daysAgo == 1;
      final timeIn = DateTime(day.year, day.month, day.day, 8, 4 + userId);
      await db.insert('attendance', {
        'user_id': userId,
        'date': AppDates.day(day),
        'time_in': AppDates.time(timeIn),
        'time_out': onDuty ? null : '05:15 PM',
        'time_in_lat': 28.5562,
        'time_in_long': 77.1000,
        'time_out_lat': onDuty ? null : 28.5562,
        'time_out_long': onDuty ? null : 77.1000,
        'time_in_image': null,
        'time_out_image': null,
        'status': 'Present',
      });
    }
  }

  for (final userId in [2, 3]) {
    await db.insert('selected_staff', {'user_id': userId});
  }
}

Map<String, Object?> _bin(
  int id,
  String binNo,
  String stream,
  String binType,
  String area,
  String location,
  double latitude,
  double longitude,
  String sensorStatus,
  int hasSensor,
) {
  return {
    'id': id,
    'bin_no': binNo,
    'stream': stream,
    'bin_type': binType,
    'area': area,
    'location_text': location,
    'latitude': latitude,
    'longitude': longitude,
    'sensor_status': sensorStatus,
    'has_sensor': hasSensor,
    'qr_code': CommonBinQr.value,
  };
}

Map<String, Object?> _stop(
  int id,
  int routeId,
  int binId,
  int order,
  String time,
  String area,
) {
  return {
    'id': id,
    'route_id': routeId,
    'bin_id': binId,
    'stop_order': order,
    'start_time': time,
    'area': area,
  };
}

Map<String, Object?> _alert(
  int id,
  int binId,
  String status,
  String filledAt,
  int? userId,
  String? name,
  int createdBy,
) {
  return {
    'id': id,
    'bin_id': binId,
    'status': status,
    'filled_at': filledAt,
    'assigned_user_id': userId,
    'assigned_name': name,
    'created_by': createdBy,
  };
}

Future<void> _task(
  DatabaseExecutor db, {
  required int id,
  required String title,
  required String description,
  required DateTime date,
  required int routeId,
  required int driverId,
  required int handler1,
  int? handler2,
  int? handler3,
  required int status,
  required List<String> streams,
  String? supervisorRemark,
  String? workerRemark,
}) async {
  await db.insert('tasks', {
    'id': id,
    'title': title,
    'description': description,
    'task_date': AppDates.day(date),
    'route_id': routeId,
    'driver_id': driverId,
    'handler1_id': handler1,
    'handler2_id': handler2,
    'handler3_id': handler3,
    'status': status,
    'created_by': 1,
    'supervisor_remark': supervisorRemark,
    'worker_remark': workerRemark,
  });
  // One shared 2-hour shift window for all streams on the task.
  final shift = DutyShifts.all[(routeId - 1) % DutyShifts.all.length];
  for (var i = 0; i < streams.length; i++) {
    await db.insert('task_streams', {
      'task_id': id,
      'stream': streams[i],
      'sort_order': i,
      'window_start': shift.windowStart,
      'window_end': shift.windowEnd,
    });
  }
}
