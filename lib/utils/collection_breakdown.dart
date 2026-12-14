import 'package:wastech_field/data/catalog.dart';

/// Rolls any stored waste line into the collection form fields.
/// Plastic, cardboard, and thermocol stay themselves. Wet lines stay wet.
/// Every other dry type is counted as Other.
class CollectionBreakdown {
  const CollectionBreakdown._();

  static final _part = RegExp(
    r'^(.+?)\s+([\d.]+)\s*kg(?:\s*<photo>(.*)</photo>)?$',
    caseSensitive: false,
  );

  static Map<String, double> totals(String raw) {
    final sums = {for (final name in CollectionCategories.all) name: 0.0};
    for (final part in raw.split(' · ')) {
      final match = _part.firstMatch(part.trim());
      if (match == null) continue;
      final kg = double.tryParse(match.group(2)!) ?? 0;
      if (kg <= 0) continue;
      final bucket = bucketFor(match.group(1)!);
      sums[bucket] = (sums[bucket] ?? 0) + kg;
    }
    return sums;
  }

  static Map<String, String> photos(String raw) {
    final found = <String, String>{};
    for (final part in raw.split(' · ')) {
      final match = _part.firstMatch(part.trim());
      if (match == null) continue;
      final photo = match.group(3);
      if (photo == null || photo.isEmpty) continue;
      final bucket = bucketFor(match.group(1)!);
      found.putIfAbsent(bucket, () => photo);
    }
    return found;
  }

  /// First photo found in a stored breakdown string, if any.
  static String? firstPhoto(String raw) {
    for (final part in raw.split(' · ')) {
      final match = _part.firstMatch(part.trim());
      if (match == null) continue;
      final photo = match.group(3);
      if (photo != null && photo.isNotEmpty) return photo;
    }
    return null;
  }

  static String bucketFor(String label) {
    final name = label.trim().toLowerCase();
    if (name == CollectionCategories.wet.toLowerCase() ||
        name.contains('wet') ||
        name.contains('food') ||
        name.contains('liquid') ||
        name.contains('organic')) {
      return CollectionCategories.wet;
    }
    if (name.contains('plastic')) return CollectionCategories.plastic;
    if (name.contains('cardboard') || name.contains('paper')) {
      return CollectionCategories.cardboard;
    }
    if (name.contains('thermocol')) return CollectionCategories.thermocol;
    return CollectionCategories.other;
  }
}
