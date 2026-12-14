import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/route_repository.dart';
import 'package:wastech_field/repository/weight_repository.dart';
import 'package:wastech_field/utils/weight_entry_lookup.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final directory =
        await Directory.systemTemp.createTemp('route_bins_completion_test_');
    addTearDown(() => directory.delete(recursive: true));
    await databaseFactory.setDatabasesPath(directory.path);
    await DatabaseHelper.instance.database;
  });

  test('seed task 1: only bins with weight rows show as weighed', () async {
    const taskId = 1;
    const routeId = 1;
    final routes = RouteRepository();
    final weights = WeightRepository();
    final stops = await routes.stopsFor(routeId);
    final entries = await weights.forTask(taskId);
    final byBin = taskWeightEntriesByBinId(entries, taskId: taskId);

    expect(byBin.keys, {1, 2, 3});
    expect(stops.map((s) => s.binId).toList(), [1, 2, 3, 8, 13, 14]);

    for (final stop in stops) {
      final weighed = isRouteStopWeighed(byBin, stop);
      if (stop.binId == 8 || stop.binId == 13 || stop.binId == 14) {
        expect(weighed, isFalse, reason: 'stop ${stop.binNo} has no task-1 weight');
      } else {
        expect(weighed, isTrue, reason: 'stop ${stop.binNo}');
      }
    }
  });

  test('seed task 3: home card must not treat route as all bins complete', () async {
    const taskId = 3;
    final routes = RouteRepository();
    final weights = WeightRepository();
    final stops = await routes.stopsFor(3);
    final entries = await weights.forTask(taskId);
    final progress = routeBinProgress(
      stops: stops,
      weights: entries,
      taskId: taskId,
    );
    final byBin = taskWeightEntriesByBinId(entries, taskId: taskId);

    expect(progress, (done: 1, total: 5));
    expect(areAllRouteStopsWeighed(stops, byBin), isFalse);
    expect(
      todayRouteBinStatus(stops: stops, weights: entries, taskId: taskId),
      TodayRouteBinStatus.inProgress,
    );
    expect(
      todayRouteBinStatusLabel(TodayRouteBinStatus.inProgress),
      'In Progress',
    );
    expect(
      todayRouteBinStatusLabel(
        todayRouteBinStatus(stops: stops, weights: entries, taskId: taskId),
      ),
      isNot('Collected'),
    );
    expect(
      todayRouteBinStatusLabel(
        todayRouteBinStatus(stops: stops, weights: entries, taskId: taskId),
      ),
      isNot('Completed'),
    );
  });

  test('home chips: none, partial, and all bins by bin id', () async {
    final routes = RouteRepository();
    final weights = WeightRepository();

    final yardStops = await routes.stopsFor(3);
    final none = await weights.forTask(6);
    expect(
      todayRouteBinStatus(stops: yardStops, weights: none, taskId: 6),
      TodayRouteBinStatus.collect,
    );
    expect(
      todayRouteBinStatusLabel(TodayRouteBinStatus.collect),
      'Collect',
    );

    final partial = await weights.forTask(3);
    expect(routeBinProgress(stops: yardStops, weights: partial, taskId: 3),
        (done: 1, total: 5));
    expect(
      todayRouteBinStatus(stops: yardStops, weights: partial, taskId: 3),
      TodayRouteBinStatus.inProgress,
    );

    final allWeighed = [
      for (final stop in yardStops)
        WeightEntry(
          source: 'task',
          taskId: 3,
          binId: stop.binId,
          stream: stop.stream,
          entryMode: 'kilograms',
          kilograms: 1,
          result: 'Pass',
          ewasteDryPoint: false,
          createdBy: 1,
          createdAt: '2026-12-13',
        ),
    ];
    expect(
      todayRouteBinStatus(stops: yardStops, weights: allWeighed, taskId: 3),
      TodayRouteBinStatus.collected,
    );
    expect(
      todayRouteBinStatusLabel(TodayRouteBinStatus.collected),
      'Collected',
    );
  });

  test('3 of 4 weighed terminal route stays out of Finish', () async {
    final routes = RouteRepository();
    final weights = WeightRepository();
    final stops = await routes.stopsFor(1);
    final entries = await weights.forTask(1);
    expect(
      routeBinProgress(stops: stops, weights: entries, taskId: 1),
      (done: 3, total: 6),
    );
    expect(
      isRouteFullyCollected(stops: stops, weights: entries, taskId: 1),
      isFalse,
    );
  });

  test('seed task 3 yard: hazardous stop must not inherit bin 5 weight', () async {
    const taskId = 3;
    const routeId = 3;
    final routes = RouteRepository();
    final weights = WeightRepository();
    final stops = await routes.stopsFor(routeId);
    final entries = await weights.forTask(taskId);
    final byBin = taskWeightEntriesByBinId(entries, taskId: taskId);

    expect(byBin.keys, {5, 6, 7});
    final hazardousStop = stops.singleWhere((s) => s.binId == 11);
    expect(hazardousStop.stream, 'Hazardous');
    expect(
      isRouteStopWeighed(byBin, hazardousStop),
      isFalse,
      reason: 'weight is on bin 5, not stop bin 11',
    );
    expect(isRouteStopWeighed(byBin, stops.singleWhere((s) => s.binId == 7)),
        isTrue);
    expect(isRouteStopWeighed(byBin, stops.singleWhere((s) => s.binId == 12)),
        isFalse);
    expect(isRouteStopWeighed(byBin, stops.singleWhere((s) => s.binId == 10)),
        isFalse);
  });
}