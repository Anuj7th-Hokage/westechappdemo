import 'package:wastech_field/models/models.dart';

bool storedOnDateTooOld(DateTime stored, DateTime today) {
  final storedDay = DateTime(stored.year, stored.month, stored.day);
  final todayDay = DateTime(today.year, today.month, today.day);
  final oldest = todayDay.subtract(const Duration(days: 90));
  return storedDay.isBefore(oldest);
}

/// The employee never picks Pass or Fail. E-Waste without the dry-point
/// checkbox is the only new row that is saved as Fail.
String weightResult({
  required String stream,
  required bool none,
  required bool ewasteDryPoint,
}) {
  if (none) return 'Pass';
  if (stream == 'E-Waste' && !ewasteDryPoint) return 'Fail';
  return 'Pass';
}

String formatKilograms(WeightEntry entry) {
  if (entry.entryMode == 'none' || entry.kilograms == null) return 'None';
  return '${entry.kilograms!.toStringAsFixed(1)} kg';
}
