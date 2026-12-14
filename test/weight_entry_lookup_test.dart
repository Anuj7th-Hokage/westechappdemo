import 'package:flutter_test/flutter_test.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/utils/weight_entry_lookup.dart';

RouteStopView _stop({required int binId, required String stream}) {
  return RouteStopView(
    id: binId,
    routeId: 1,
    binId: binId,
    stopOrder: 1,
    startTime: '09:00 AM',
    area: 'Area',
    binNo: 'BIN-$binId',
    stream: stream,
    binType: '1100 L',
    locationText: 'Location',
    qrCode: 'qr',
  );
}

WeightEntry _entry({
  required int taskId,
  required int binId,
  required String stream,
}) {
  return WeightEntry(
    source: 'task',
    taskId: taskId,
    binId: binId,
    stream: stream,
    entryMode: 'kilograms',
    kilograms: 10,
    result: 'Pass',
    ewasteDryPoint: false,
    createdBy: 1,
    createdAt: '2026-01-01',
  );
}

void main() {
  test('weightEntryForStop matches bin id only, not shared stream', () {
    final entries = [
      _entry(taskId: 1, binId: 1, stream: 'Wet'),
      _entry(taskId: 1, binId: 5, stream: 'Hazardous'),
    ];

    expect(
      weightEntryForStop(entries, _stop(binId: 1, stream: 'Wet'), taskId: 1),
      isNotNull,
    );
    expect(
      weightEntryForStop(entries, _stop(binId: 8, stream: 'Wet'), taskId: 1),
      isNull,
    );
    expect(
      weightEntryForStop(
        entries,
        _stop(binId: 11, stream: 'Hazardous'),
        taskId: 1,
      ),
      isNull,
    );
    expect(
      weightEntryForStop(
        entries,
        _stop(binId: 5, stream: 'Hazardous'),
        taskId: 1,
      ),
      isNotNull,
    );
  });

  test('taskWeightEntriesByBinId ignores other tasks', () {
    final entries = [
      _entry(taskId: 2, binId: 9, stream: 'Dry'),
      _entry(taskId: 1, binId: 1, stream: 'Wet'),
    ];
    final map = taskWeightEntriesByBinId(entries, taskId: 1);
    expect(map.keys, {1});
    expect(isRouteStopWeighed(map, _stop(binId: 9, stream: 'Dry')), isFalse);
  });
}