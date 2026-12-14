import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';

class InspectionRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  static const _select = '''
    SELECT i.*, b.bin_no AS bin_no,
           d.name AS driver_name,
           h1.name AS handler1_name,
           h2.name AS handler2_name,
           h3.name AS handler3_name
    FROM inspections i
    JOIN bins b ON b.id = i.bin_id
    JOIN users d ON d.id = i.driver_id
    JOIN users h1 ON h1.id = i.handler1_id
    LEFT JOIN users h2 ON h2.id = i.handler2_id
    LEFT JOIN users h3 ON h3.id = i.handler3_id
  ''';

  Future<List<InspectionView>> list({
    String? status,
    int? employeeId,
    String? start,
    String? end,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (status != null) {
      where.add('i.status = ?');
      args.add(status);
    }
    if (employeeId != null) {
      where.add(
        '(i.driver_id = ? OR i.handler1_id = ? OR i.handler2_id = ? OR i.handler3_id = ?)',
      );
      args.addAll([employeeId, employeeId, employeeId, employeeId]);
    }
    if (start != null) {
      where.add('i.inspection_date >= ?');
      args.add(start);
    }
    if (end != null) {
      where.add('i.inspection_date <= ?');
      args.add(end);
    }
    final rows = await (await _db).rawQuery('''
      $_select
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY i.inspection_date DESC, i.id DESC
      ''', args);
    return rows.map(InspectionView.fromMap).toList();
  }

  Future<InspectionView?> getById(int id) async {
    final rows = await (await _db).rawQuery('$_select WHERE i.id = ?', [id]);
    if (rows.isEmpty) return null;
    return InspectionView.fromMap(rows.first);
  }

  Future<int> create({
    required int binId,
    required String? stream,
    required String title,
    required String? instructions,
    required String inspectionDate,
    required String inspectionTime,
    required int driverId,
    required int handler1Id,
    required int? handler2Id,
    required int? handler3Id,
    required int createdBy,
    required String? beforeImagePath,
    required int? sourceWeightEntryId,
  }) async {
    return (await _db).insert('inspections', {
      'bin_id': binId,
      'stream': stream,
      'title': title,
      'instructions': instructions,
      'inspection_date': inspectionDate,
      'inspection_time': inspectionTime,
      'driver_id': driverId,
      'handler1_id': handler1Id,
      'handler2_id': handler2Id,
      'handler3_id': handler3Id,
      'status': 'Pending',
      'before_image_path': beforeImagePath,
      'after_image_path': null,
      'proof_remark': null,
      'start_date': null,
      'start_time': null,
      'complete_date': null,
      'complete_time': null,
      'created_by': createdBy,
      'source_weight_entry_id': sourceWeightEntryId,
    });
  }

  Future<void> update({
    required int id,
    required int binId,
    required String? stream,
    required String title,
    required String? instructions,
    required int driverId,
    required int handler1Id,
    required int? handler2Id,
    required int? handler3Id,
    required String? beforeImagePath,
  }) async {
    await (await _db).update(
      'inspections',
      {
        'bin_id': binId,
        'stream': stream,
        'title': title,
        'instructions': instructions,
        'driver_id': driverId,
        'handler1_id': handler1Id,
        'handler2_id': handler2Id,
        'handler3_id': handler3Id,
        'before_image_path': beforeImagePath,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id) async {
    await (await _db).delete('inspections', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close({
    required int id,
    required String remark,
    required String afterImage,
    required String completeDate,
    required String completeTime,
  }) async {
    await (await _db).update(
      'inspections',
      {
        'status': 'Closed',
        'proof_remark': remark,
        'after_image_path': afterImage,
        'complete_date': completeDate,
        'complete_time': completeTime,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
