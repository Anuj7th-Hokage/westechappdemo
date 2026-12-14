import 'package:wastech_field/models/models.dart';

/// Divides a task's 2-hour window into per-bin start times
/// (e.g. 02:00 PM, 02:20 PM, 02:40 PM …).
class RouteBinSlots {
  const RouteBinSlots._();

  static const preferredStepMinutes = 20;

  /// One label per bin, in route order.
  static List<String> forTask(TaskView task, int count) {
    if (count <= 0) return const [];
    String? start;
    String? end;
    if (task.beans.isNotEmpty) {
      start = task.beans.first.windowStart;
      end = task.beans.first.windowEnd;
    }
    if ((start == null || start.trim().isEmpty) &&
        task.assignedWindow.contains('–')) {
      final parts = task.assignedWindow.split('–');
      if (parts.length == 2) {
        start = parts[0].trim();
        end = parts[1].trim();
      }
    }
    return forWindow(windowStart: start, windowEnd: end, count: count);
  }

  static List<String> forWindow({
    required String? windowStart,
    required String? windowEnd,
    required int count,
  }) {
    if (count <= 0) return const [];
    final start = _parseClock(windowStart);
    if (start == null) {
      final fallback = windowStart?.trim() ?? '';
      return List<String>.filled(count, fallback);
    }
    final end = _parseClock(windowEnd);
    final startMinutes = start.$1 * 60 + start.$2;
    final endMinutes = end == null
        ? startMinutes + 120
        : end.$1 * 60 + end.$2;
    final span = endMinutes > startMinutes ? endMinutes - startMinutes : 120;
    final step = count <= 1
        ? 0
        : ((count - 1) * preferredStepMinutes <= span
              ? preferredStepMinutes
              : (span / count).floor().clamp(1, span));
    return [
      for (var i = 0; i < count; i++)
        _formatClock(startMinutes + i * step),
    ];
  }

  static (int, int)? _parseClock(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(raw.trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour < 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return (hour, minute);
  }

  static String _formatClock(int totalMinutes) {
    final normalized = ((totalMinutes % (24 * 60)) + (24 * 60)) % (24 * 60);
    final hour = normalized ~/ 60;
    final minute = normalized % 60;
    final period = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final hh = h12.toString().padLeft(2, '0');
    final mm = minute.toString().padLeft(2, '0');
    return '$hh:$mm $period';
  }
}
