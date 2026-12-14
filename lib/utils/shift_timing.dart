import 'package:wastech_field/models/models.dart';

/// Named shift with readable start/end for display.
class ShiftTiming {
  const ShiftTiming({
    required this.name,
    required this.start,
    required this.end,
  });

  final String name;
  final String start;
  final String end;

  /// e.g. "Morning Shift: 10:00 AM – 12:00 PM"
  String get line {
    if (start == '—' && end == '—') return 'No shift assigned';
    final title = name.toLowerCase().endsWith('shift') ? name : '$name Shift';
    return '$title: $start – $end';
  }

  /// Seeded / default morning window.
  static const morning = ShiftTiming(
    name: 'Morning',
    start: '10:00 AM',
    end: '12:00 PM',
  );

  static const afternoon = ShiftTiming(
    name: 'Afternoon',
    start: '12:00 PM',
    end: '2:00 PM',
  );

  /// Map assigned route shift label → display name + times.
  static ShiftTiming fromAssigned(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return morning;
    final lower = value.toLowerCase();
    if (lower == 'morning' || lower == 'morning shift') return morning;
    if (lower == 'afternoon' || lower == 'afternoon shift') return afternoon;
    if (lower.contains('evening') || lower.contains('night')) {
      return const ShiftTiming(
        name: 'Evening',
        start: '4:00 PM',
        end: '6:00 PM',
      );
    }
    // Catalog ranges like "10:00–12:00" / "12–2"
    final parts = value.split(RegExp(r'[–-]'));
    if (parts.length == 2) {
      final start = _toAmPm(parts[0].trim());
      final end = _toAmPm(parts[1].trim());
      return ShiftTiming(
        name: _nameFromStartHour(parts[0].trim()),
        start: start,
        end: end,
      );
    }
    return ShiftTiming(name: value, start: '—', end: '—');
  }

  /// Prefer the first non-empty route shift from today's tasks.
  static ShiftTiming fromTasks(Iterable<TaskView>? tasks) {
    if (tasks == null) return morning;
    final fromRoute = tasks
        .map((task) => task.routeShift.trim())
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    return fromAssigned(fromRoute);
  }

  static String _nameFromStartHour(String hhmm) {
    final match = RegExp(r'^(\d{1,2})').firstMatch(hhmm);
    if (match == null) return 'Shift';
    final hour = int.tryParse(match.group(1)!) ?? 9;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }

  static String _toAmPm(String hhmm) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(hhmm);
    if (match == null) return hhmm;
    var hour = int.parse(match.group(1)!);
    final minute = match.group(2)!;
    final suffix = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12 == 0 ? 12 : hour % 12;
    return '$hour:$minute $suffix';
  }
}
