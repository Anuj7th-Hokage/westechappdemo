import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/utils/parsers.dart';

class SelectedStaffRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<Set<int>> selectedIds() async {
    final rows = await (await _db).query('selected_staff');
    return rows.map((row) => asInt(row['user_id'])).toSet();
  }

  Future<List<AppUser>> selectedUsers() async {
    final rows = await (await _db).rawQuery('''
      SELECT u.* FROM users u
      INNER JOIN selected_staff s ON s.user_id = u.id
      ORDER BY u.name COLLATE NOCASE
    ''');
    return rows.map(AppUser.fromMap).toList();
  }

  Future<void> toggle(int userId) async {
    final db = await _db;
    final existing = await db.query(
      'selected_staff',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (existing.isEmpty) {
      await db.insert('selected_staff', {'user_id': userId});
    } else {
      await db.delete(
        'selected_staff',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
    }
  }
}
