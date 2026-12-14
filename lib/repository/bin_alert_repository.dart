import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/utils/app_dates.dart';

class BinAlertRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<BinAlertView>> list({String? status, int? assignedUserId}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (status != null) {
      where.add('a.status = ?');
      args.add(status);
    }
    if (assignedUserId != null) {
      where.add('a.assigned_user_id = ?');
      args.add(assignedUserId);
    }
    final rows = await (await _db).rawQuery('''
      SELECT
        a.id AS id,
        a.bin_id AS bin_id,
        a.status AS status,
        a.filled_at AS filled_at,
        a.assigned_user_id AS assigned_user_id,
        a.assigned_name AS assigned_name,
        a.created_by AS created_by,
        b.bin_no AS bin_no,
        b.stream AS stream,
        b.bin_type AS bin_type,
        b.area AS area,
        b.location_text AS location_text,
        b.latitude AS latitude,
        b.longitude AS longitude,
        b.qr_code AS qr_code,
        u.mobile AS assignee_mobile,
        w.id AS w_id,
        w.source AS w_source,
        w.bin_alert_id AS w_bin_alert_id,
        w.task_id AS w_task_id,
        w.bin_id AS w_bin_id,
        w.stream AS w_stream,
        w.entry_mode AS w_entry_mode,
        w.kilograms AS w_kilograms,
        w.result AS w_result,
        w.photo_path AS w_photo_path,
        w.hazardous_item AS w_hazardous_item,
        w.container_label AS w_container_label,
        w.stored_on_date AS w_stored_on_date,
        w.ewaste_dry_point AS w_ewaste_dry_point,
        w.scrap_material AS w_scrap_material,
        w.created_by AS w_created_by,
        w.created_at AS w_created_at
      FROM bin_alerts a
      JOIN bins b ON b.id = a.bin_id
      LEFT JOIN users u ON u.id = a.assigned_user_id
      LEFT JOIN weight_entries w
        ON w.bin_alert_id = a.id AND w.source = 'bin_alert'
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY a.id DESC
      ''', args);
    final seen = <int, BinAlertView>{};
    for (final row in rows) {
      final view = BinAlertView.fromJoined(row);
      seen.putIfAbsent(view.id, () => view);
    }
    return seen.values.toList();
  }

  Future<bool> hasOpen(int binId) async {
    final rows = await (await _db).query(
      'bin_alerts',
      columns: ['id'],
      where: 'bin_id = ? AND status IN (?, ?)',
      whereArgs: [binId, 'Pending', 'Assigned'],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> createPending({
    required int binId,
    required int createdBy,
  }) async {
    return (await _db).insert('bin_alerts', {
      'bin_id': binId,
      'status': 'Pending',
      'filled_at': AppDates.stamp(DateTime.now()),
      'assigned_user_id': null,
      'assigned_name': null,
      'created_by': createdBy,
    });
  }

  Future<void> assign({
    required int alertId,
    required int userId,
    required String name,
  }) async {
    await (await _db).update(
      'bin_alerts',
      {'assigned_user_id': userId, 'assigned_name': name, 'status': 'Assigned'},
      where: 'id = ?',
      whereArgs: [alertId],
    );
  }

  Future<void> assignBin({
    required int binId,
    required int userId,
    required String name,
    required int createdBy,
  }) async {
    final db = await _db;
    final open = await db.query(
      'bin_alerts',
      where: 'bin_id = ? AND status IN (?, ?)',
      whereArgs: [binId, 'Pending', 'Assigned'],
      orderBy: 'id DESC',
      limit: 1,
    );
    if (open.isEmpty) {
      await db.insert('bin_alerts', {
        'bin_id': binId,
        'status': 'Assigned',
        'filled_at': AppDates.stamp(DateTime.now()),
        'assigned_user_id': userId,
        'assigned_name': name,
        'created_by': createdBy,
      });
      return;
    }
    await assign(alertId: open.first['id'] as int, userId: userId, name: name);
  }

  Future<void> markEmptied(int id) async {
    await (await _db).update(
      'bin_alerts',
      {'status': 'Emptied'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'weight_entries',
        where: 'bin_alert_id = ?',
        whereArgs: [id],
      );
      await txn.delete('bin_alerts', where: 'id = ?', whereArgs: [id]);
    });
  }
}
