import 'package:wastech_field/models/models.dart';

/// Task weight rows for this task, keyed by [WeightEntry.binId] only.
/// Ignores stream; never attributes one bin's weight to another stop.
Map<int, WeightEntry> taskWeightEntriesByBinId(
  List<WeightEntry> entries, {
  required int taskId,
}) {
  final byBin = <int, WeightEntry>{};
  for (final entry in entries) {
    if (entry.source != 'task') continue;
    if (entry.taskId != taskId) continue;
    byBin[entry.binId] = entry;
  }
  return byBin;
}

/// Weight row for this route stop on this task, matched only by [RouteStopView.binId].
WeightEntry? weightEntryForStop(
  List<WeightEntry> entries,
  RouteStopView stop, {
  int? taskId,
}) {
  for (final entry in entries) {
    if (entry.source != 'task') continue;
    if (taskId != null && entry.taskId != taskId) continue;
    if (entry.binId == stop.binId) return entry;
  }
  return null;
}

bool isRouteStopWeighed(
  Map<int, WeightEntry> weightsByBinId,
  RouteStopView stop,
) =>
    weightsByBinId.containsKey(stop.binId);

bool areAllRouteStopsWeighed(
  List<RouteStopView> stops,
  Map<int, WeightEntry> weightsByBinId,
) {
  if (stops.isEmpty) return false;
  for (final stop in stops) {
    if (!isRouteStopWeighed(weightsByBinId, stop)) return false;
  }
  return true;
}

/// Bins on this route that have a task weight row for [taskId] (by bin id).
({int done, int total}) routeBinProgress({
  required List<RouteStopView> stops,
  required List<WeightEntry> weights,
  required int taskId,
}) {
  final byBin = taskWeightEntriesByBinId(weights, taskId: taskId);
  var done = 0;
  for (final stop in stops) {
    if (isRouteStopWeighed(byBin, stop)) done++;
  }
  return (done: done, total: stops.length);
}

/// Finish-list gate: every stop bin id has a weight row on this task.
bool isRouteFullyCollected({
  required List<RouteStopView> stops,
  required List<WeightEntry> weights,
  required int taskId,
}) {
  final byBin = taskWeightEntriesByBinId(weights, taskId: taskId);
  return areAllRouteStopsWeighed(stops, byBin);
}

/// Home card chip. Counts only this task's weight rows whose bin id is on the route.
/// Never uses task.status or waste-stream matching.
enum TodayRouteBinStatus { collect, inProgress, collected }

TodayRouteBinStatus todayRouteBinStatus({
  required List<RouteStopView> stops,
  required List<WeightEntry> weights,
  required int taskId,
}) {
  if (stops.isEmpty) return TodayRouteBinStatus.collect;
  final progress = routeBinProgress(
    stops: stops,
    weights: weights,
    taskId: taskId,
  );
  if (progress.done <= 0) return TodayRouteBinStatus.collect;
  if (progress.done >= progress.total) return TodayRouteBinStatus.collected;
  return TodayRouteBinStatus.inProgress;
}

String todayRouteBinStatusLabel(TodayRouteBinStatus status) {
  return switch (status) {
    TodayRouteBinStatus.collect => 'Collect',
    TodayRouteBinStatus.inProgress => 'In Progress',
    TodayRouteBinStatus.collected => 'Collected',
  };
}