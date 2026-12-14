import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';

class BinRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<BinRecord>> all() async {
    final rows = await (await _db).query('bins', orderBy: 'bin_no');
    return rows.map(BinRecord.fromMap).toList();
  }

  Future<BinRecord?> byId(int id) async {
    final rows = await (await _db).query(
      'bins',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return BinRecord.fromMap(rows.first);
  }

  Future<List<BinRecord>> offline() async {
    final rows = await (await _db).query(
      'bins',
      where: 'has_sensor = 1 AND sensor_status = ?',
      whereArgs: ['Offline'],
      orderBy: 'bin_no',
    );
    return rows.map(BinRecord.fromMap).toList();
  }
}
