import 'package:flutter/foundation.dart';
import 'package:wastech_field/db/database_helper.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/repository/attendance_repository.dart';
import 'package:wastech_field/repository/user_repository.dart';
import 'package:wastech_field/services/session_service.dart';

class SessionController extends ChangeNotifier {
  final _users = UserRepository();
  final _attendance = AttendanceRepository();

  AppUser? user;
  AttendanceRecord? todayOpen;

  bool get isOnDuty => todayOpen != null;

  Future<bool> restore() async {
    await DatabaseHelper.instance.database;
    final id = await SessionService.userId();
    if (id == null) {
      user = null;
      todayOpen = null;
      notifyListeners();
      return false;
    }
    final loaded = await _users.getById(id);
    if (loaded == null) {
      await SessionService.clear();
      user = null;
      todayOpen = null;
      notifyListeners();
      return false;
    }
    user = loaded;
    await refreshAttendance();
    return true;
  }

  Future<void> setUser(AppUser next) async {
    user = next;
    await SessionService.save(next.id);
    await refreshAttendance();
  }

  void updateUser(AppUser next) {
    user = next;
    notifyListeners();
  }

  Future<void> logout() async {
    await SessionService.clear();
    user = null;
    todayOpen = null;
    notifyListeners();
  }

  Future<void> refreshAttendance() async {
    final current = user;
    if (current == null) {
      todayOpen = null;
    } else {
      todayOpen = await _attendance.openToday(current.id);
    }
    notifyListeners();
  }
}
