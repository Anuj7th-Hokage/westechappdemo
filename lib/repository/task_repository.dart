import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/utils/parsers.dart';

class TaskRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<TaskView>> list({
    int? status,
    int? employeeId,
    String? onDate,
    String? start,
    String? end,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (status != null) {
      where.add('t.status = ?');
      args.add(status);
    }
    if (employeeId != null) {
      where.add(
        '(t.driver_id = ? OR t.handler1_id = ? OR t.handler2_id = ? OR t.handler3_id = ?)',
      );
      args.addAll([employeeId, employeeId, employeeId, employeeId]);
    }
    if (onDate != null) {
      where.add('t.task_date = ?');
      args.add(onDate);
    }
    if (start != null) {
      where.add('t.task_date >= ?');
      args.add(start);
    }
    if (end != null) {
      where.add('t.task_date <= ?');
      args.add(end);
    }
    return _query(where, args);
  }

  Future<TaskView?> getById(int id) async {
    final rows = await _query(['t.id = ?'], [id]);
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<List<TaskView>> _query(List<String> where, List<Object?> args) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT t.*, r.name AS route_name, r.shift AS route_shift,
             d.name AS driver_name,
             h1.name AS handler1_name,
             h2.name AS handler2_name,
             h3.name AS handler3_name
      FROM tasks t
      JOIN routes r ON r.id = t.route_id
      JOIN users d ON d.id = t.driver_id
      JOIN users h1 ON h1.id = t.handler1_id
      LEFT JOIN users h2 ON h2.id = t.handler2_id
      LEFT JOIN users h3 ON h3.id = t.handler3_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY t.task_date DESC, t.id DESC
      ''', args);
    final tasks = rows.map(TaskView.fromMap).toList();
    if (tasks.isEmpty) return tasks;
    final ids = tasks.map((task) => task.id).toList();
    final marks = List.filled(ids.length, '?').join(',');
    final streamRows = await db.rawQuery('''
      SELECT task_id, stream, sort_order, window_start, window_end
      FROM task_streams
      WHERE task_id IN ($marks)
      ORDER BY task_id, sort_order, id
      ''', ids);
    final grouped = <int, List<TaskBean>>{};
    for (final row in streamRows) {
      grouped
          .putIfAbsent(asInt(row['task_id']), () => [])
          .add(TaskBean.fromMap(row));
    }
    return [
      for (final task in tasks)
        task.copyWith(beans: grouped[task.id] ?? const []),
    ];
  }

  Future<int> create({
    required String title,
    required String? description,
    required String taskDate,
    required int routeId,
    required int driverId,
    required int handler1Id,
    required int? handler2Id,
    required int? handler3Id,
    required int createdBy,
    required List<TaskBean> beans,
  }) async {
    final db = await _db;
    return db.transaction((txn) async {
      final id = await txn.insert('tasks', {
        'title': title,
        'description': description,
        'task_date': taskDate,
        'route_id': routeId,
        'driver_id': driverId,
        'handler1_id': handler1Id,
        'handler2_id': handler2Id,
        'handler3_id': handler3Id,
        'status': 0,
        'created_by': createdBy,
        'supervisor_remark': null,
        'worker_remark': null,
      });
      await _replaceBeans(txn, id, beans);
      return id;
    });
  }

  Future<void> update({
    required int id,
    required String title,
    required String? description,
    required String taskDate,
    required int routeId,
    required int driverId,
    required int handler1Id,
    required int? handler2Id,
    required int? handler3Id,
    required List<TaskBean> beans,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update(
        'tasks',
        {
          'title': title,
          'description': description,
          'task_date': taskDate,
          'route_id': routeId,
          'driver_id': driverId,
          'handler1_id': handler1Id,
          'handler2_id': handler2Id,
          'handler3_id': handler3Id,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      await _replaceBeans(txn, id, beans);
    });
  }

  Future<void> _replaceBeans(
    DatabaseExecutor txn,
    int taskId,
    List<TaskBean> beans,
  ) async {
    await txn.delete('task_streams', where: 'task_id = ?', whereArgs: [taskId]);
    for (var i = 0; i < beans.length; i++) {
      final bean = beans[i];
      await txn.insert('task_streams', {
        'task_id': taskId,
        'stream': bean.stream,
        'sort_order': i,
        'window_start': bean.windowStart,
        'window_end': bean.windowEnd,
      });
    }
  }

  Future<void> delete(int id) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('task_streams', where: 'task_id = ?', whereArgs: [id]);
      await txn.delete('weight_entries', where: 'task_id = ?', whereArgs: [id]);
      await txn.delete('tasks', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> setStatus(int id, int status) async {
    await (await _db).update(
      'tasks',
      {'status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateWorkerRemark(int id, String? remark) async {
    await (await _db).update(
      'tasks',
      {'worker_remark': remark},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
