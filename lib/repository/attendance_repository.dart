import 'package:sqflite/sqflite.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/user_repository.dart';
import 'package:wastech_field/utils/app_dates.dart';

/// Handler (or driver) plus their attendance row for a given day, if any.
class TeamAttendanceRow {
  const TeamAttendanceRow({
    required this.user,
    this.attendance,
  });

  final AppUser user;
  final AttendanceRecord? attendance;
}

class AttendanceRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  /// Every handler in the system for [date], with that day's punch-in/out when present.
  Future<List<TeamAttendanceRow>> teamForDate(String date) async {
    final users = await UserRepository().allHandlers();
    final rows = await (await _db).query(
      'attendance',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'id DESC',
    );
    final byUser = <int, AttendanceRecord>{};
    for (final row in rows) {
      final record = AttendanceRecord.fromMap(row);
      byUser.putIfAbsent(record.userId, () => record);
    }
    return [
      for (final user in users)
        TeamAttendanceRow(user: user, attendance: byUser[user.id]),
    ];
  }

  Future<AttendanceRecord?> openToday(int userId) async {
    final rows = await (await _db).query(
      'attendance',
      where: 'user_id = ? AND date = ? AND time_out IS NULL',
      whereArgs: [userId, AppDates.day(DateTime.now())],
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AttendanceRecord.fromMap(rows.first);
  }

  Future<List<AttendanceRecord>> forUser(
    int userId, {
    String? start,
    String? end,
  }) async {
    final where = <String>['user_id = ?'];
    final args = <Object?>[userId];
    if (start != null) {
      where.add('date >= ?');
      args.add(start);
    }
    if (end != null) {
      where.add('date <= ?');
      args.add(end);
    }
    final rows = await (await _db).query(
      'attendance',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<AttendanceRecord?> latest(int userId) async {
    final rows = await (await _db).query(
      'attendance',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date DESC, id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AttendanceRecord.fromMap(rows.first);
  }

  Future<void> insert(AttendanceRecord record) async {
    await (await _db).insert('attendance', record.toMap());
  }

  Future<void> signOut({
    required int id,
    required String timeOut,
    String? image,
    double? latitude,
    double? longitude,
  }) async {
    await (await _db).update(
      'attendance',
      {
        'time_out': timeOut,
        'time_out_image': image,
        'time_out_lat': latitude,
        'time_out_long': longitude,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
