import 'package:intl/intl.dart';

class WeekRange {
  const WeekRange(this.start, this.end);

  final String start;
  final String end;
}

class AppDates {
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String day(DateTime value) {
    final y = value.year.toString().padLeft(4, '0');
    final m = value.month.toString().padLeft(2, '0');
    final d = value.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Readable calendar date, such as 12 Dec 2026.
  static String friendly(DateTime value) {
    final day = dateOnly(value);
    return '${day.day} ${_months[day.month - 1]} ${day.year}';
  }

  static String time(DateTime value) {
    final hour = value.hour;
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    final hh = hour12.toString().padLeft(2, '0');
    final mm = value.minute.toString().padLeft(2, '0');
    final suffix = hour >= 12 ? 'PM' : 'AM';
    return '$hh:$mm $suffix';
  }

  static String stamp(DateTime value) => '${day(value)} ${time(value)}';

  static DateTime parseDay(String value) {
    final parts = value.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static String weekday(String ymd) => DateFormat('EEEE').format(parseDay(ymd));

  static WeekRange thisWeek([DateTime? now]) {
    final day = dateOnly(now ?? DateTime.now());
    final monday = day.subtract(Duration(days: day.weekday - DateTime.monday));
    final sunday = monday.add(const Duration(days: 6));
    return WeekRange(AppDates.day(monday), AppDates.day(sunday));
  }

  /// A pending-task date inside the current week that is not today when possible.
  static DateTime otherDayThisWeek(DateTime now) {
    final day = dateOnly(now);
    final monday = day.subtract(Duration(days: day.weekday - DateTime.monday));
    final sunday = monday.add(const Duration(days: 6));
    final tomorrow = day.add(const Duration(days: 1));
    if (!tomorrow.isAfter(sunday)) return tomorrow;
    final yesterday = day.subtract(const Duration(days: 1));
    if (!yesterday.isBefore(monday)) return yesterday;
    return day;
  }
}
