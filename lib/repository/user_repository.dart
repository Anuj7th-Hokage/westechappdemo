import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';

class UsernameTaken implements Exception {}

class UserRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<AppUser?> getById(int id) async {
    final rows = await (await _db).query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<AppUser?> login(String username, String password) async {
    final rows = await (await _db).query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<AppUser?> matchUsernameMobile(String username, String mobile) async {
    final rows = await (await _db).query(
      'users',
      where: 'username = ? AND mobile = ?',
      whereArgs: [username, mobile],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<void> updatePassword(int id, String password) async {
    await (await _db).update(
      'users',
      {'password': password},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> update(AppUser user) async {
    try {
      await (await _db).update(
        'users',
        user.toMap(),
        where: 'id = ?',
        whereArgs: [user.id],
      );
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) throw UsernameTaken();
      rethrow;
    }
  }

  Future<List<AppUser>> byRoles(List<String> roles) async {
    if (roles.isEmpty) return [];
    final marks = List.filled(roles.length, '?').join(',');
    final rows = await (await _db).query(
      'users',
      where: 'role IN ($marks)',
      whereArgs: roles,
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(AppUser.fromMap).toList();
  }

  /// Every non-supervisor account (all handlers / field staff in the system).
  Future<List<AppUser>> allHandlers() async {
    final rows = await (await _db).query(
      'users',
      where: "LOWER(role) != 'supervisor'",
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(AppUser.fromMap).toList();
  }
}
