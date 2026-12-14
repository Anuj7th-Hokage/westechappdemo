import 'dart:io';

import 'package:wastech_field/models/models.dart';

/// Display-only weights/photo for seed task weights that have no user breakdown.
class CompletedBinDemoDisplay {
  const CompletedBinDemoDisplay._();

  static bool useDemoDetail(WeightEntry entry) {
    if (entry.source != 'task') return false;
    if (_hasUserSubmittedBreakdown(entry)) return false;
    final photo = entry.photoPath?.trim() ?? '';
    if (photo.isNotEmpty) {
      final file = File(photo);
      if (file.existsSync()) return false;
    }
    return true;
  }

  static bool _hasUserSubmittedBreakdown(WeightEntry entry) {
    final raw = (entry.hazardousItem ?? '').trim();
    if (raw.isEmpty) return false;
    if (raw.startsWith('Nothing found')) return true;
    return RegExp(r'.+\s+[\d.]+\s*kg', caseSensitive: false).hasMatch(raw);
  }

  static const _categoryDemo = <String, double>{
    'Wet Waste': 14.2,
    'Plastic': 8.6,
    'Cardboard': 6.4,
    'Thermocol': 3.1,
    'Other': 2.4,
  };

  /// Fixed demo kg per bin + field label (not persisted).
  static double kgForBin(int binId, String label) {
    final mapped = _categoryDemo[label];
    if (mapped != null) {
      final tweak = ((binId * 7 + label.hashCode) % 10) / 10.0;
      return mapped + tweak;
    }
    final seed = binId * 17 + label.hashCode;
    return 2.0 + (seed % 150) / 10.0;
  }

  /// Any non-existent path — [PhotoBox] falls back to bundled placeholder art.
  static String demoPhotoPathFor(int binId) => 'demo/waste/bin_$binId.jpg';
}