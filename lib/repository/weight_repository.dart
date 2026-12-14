import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/utils/parsers.dart';

class WeightRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<WeightEntry>> forTask(int taskId) async {
    final rows = await (await _db).query(
      'weight_entries',
      where: 'task_id = ? AND source = ?',
      whereArgs: [taskId, 'task'],
      orderBy: 'id ASC',
    );
    return rows.map(WeightEntry.fromMap).toList();
  }

  Future<Map<int, List<WeightEntry>>> forTasks(List<int> taskIds) async {
    if (taskIds.isEmpty) return {};
    final marks = List.filled(taskIds.length, '?').join(',');
    final rows = await (await _db).rawQuery('''
      SELECT * FROM weight_entries
      WHERE source = 'task' AND task_id IN ($marks)
      ORDER BY id ASC
      ''', taskIds);
    final grouped = <int, List<WeightEntry>>{};
    for (final row in rows) {
      final entry = WeightEntry.fromMap(row);
      final taskId = asInt(row['task_id']);
      grouped.putIfAbsent(taskId, () => []).add(entry);
    }
    return grouped;
  }

  Future<WeightEntry> upsert(WeightEntry entry) async {
    final db = await _db;
    final existing = entry.source == 'task'
        ? await _one(db, 'task_id = ? AND bin_id = ? AND source = ?', [
            entry.taskId,
            entry.binId,
            'task',
          ])
        : await _one(db, 'bin_alert_id = ? AND stream = ? AND source = ?', [
            entry.binAlertId,
            entry.stream,
            'bin_alert',
          ]);
    if (existing == null) {
      final id = await db.insert('weight_entries', entry.toMap());
      return entry.copyWith(id: id);
    }
    final updated = entry.copyWith(id: existing.id);
    await db.update(
      'weight_entries',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [existing.id],
    );
    return updated;
  }

  Future<WeightEntry?> _one(
    Database db,
    String where,
    List<Object?> args,
  ) async {
    final rows = await db.query(
      'weight_entries',
      where: where,
      whereArgs: args,
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return WeightEntry.fromMap(rows.first);
  }
}
