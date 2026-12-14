import 'package:flutter/material.dart';

class WasteStream {
  const WasteStream(this.name, this.color, this.extra);

  final String name;
  final Color color;
  final bool extra;
}

class WasteStreams {
  static const wet = WasteStream('Wet', Color(0xFF10B981), false);
  static const dry = WasteStream('Dry', Color(0xFF3B82F6), false);
  static const sanitary = WasteStream('Sanitary', Color(0xFFEF4444), false);
  static const specialCare = WasteStream(
    'Special Care',
    Color(0xFFEAB308),
    false,
  );
  static const hazardous = WasteStream('Hazardous', Color(0xFFF97316), true);
  static const ewaste = WasteStream('E-Waste', Color(0xFF8B5CF6), true);
  static const scrap = WasteStream('Scrap', Color(0xFF64748B), true);

  static const all = [
    wet,
    dry,
    sanitary,
    specialCare,
    hazardous,
    ewaste,
    scrap,
  ];

  static const usual = [wet, dry, sanitary, specialCare];
  static const extras = [hazardous, ewaste, scrap];

  static const scrapMaterials = [
    'Metal',
    'Clean cardboard',
    'Wooden pallets',
    'Clean plastic',
  ];

  /// Subtypes shown on weight entry — each bean has its own list.
  static const subtypesByBean = <String, List<String>>{
    'Wet': [
      'Food waste',
      'Liquid waste',
      'Organic wet',
      'Other wet',
    ],
    'Dry': [
      'Plastic',
      'Thermocol',
      'Paper',
      'Other dry',
    ],
    'Sanitary': [
      'Sanitary pads',
      'Diapers',
      'Medical sanitary',
      'Other sanitary',
    ],
    'Special Care': [
      'Isolation waste',
      'Contaminated linen',
      'Care packaging',
      'Other special care',
    ],
    'Hazardous': [
      'Chemicals',
      'Oils & solvents',
      'Batteries',
      'Other hazardous',
    ],
    'E-Waste': [
      'Cables',
      'Circuit boards',
      'Gadgets',
      'Other e-waste',
    ],
    'Scrap': [
      'Metal',
      'Clean cardboard',
      'Wooden pallets',
      'Clean plastic',
    ],
  };

  /// Weight fields for the selected bean. Falls back to a generic set.
  static List<String> subtypesFor(String beanName) {
    return subtypesByBean[beanName] ??
        const ['Type A', 'Type B', 'Type C', 'Other'];
  }

  static const inspectionTitles = [
    'Clear Garbage',
    'Clean Dustbin',
    'Clean Surrounding',
    'Place bin properly',
    'Others',
  ];

  static WasteStream byName(String name) {
    for (final stream in all) {
      if (stream.name == name) return stream;
    }
    return const WasteStream('Unknown', Color(0xFF9E9E9E), true);
  }
}

/// Shared QR payload for every bin (matches Wastech web `WASTECH-BIN-QR`).
class CommonBinQr {
  static const value = 'WASTECH-BIN-QR';
}

/// Collection form: one Wet field + Dry subparts (Plastic, Cardboard, …).
class CollectionCategories {
  static const wet = 'Wet Waste';
  static const plastic = 'Plastic';
  static const cardboard = 'Cardboard';
  static const thermocol = 'Thermocol';
  static const other = 'Other';

  static const all = [wet, plastic, cardboard, thermocol, other];

  /// Dry waste subparts (everything except wet).
  static const dry = [plastic, cardboard, thermocol, other];
}

/// Collection routes — same names/order as Wastech dashboard `seed.js`.
class AppRoutes {
  static const terminalLoopA = 'Terminal Loop A';
  static const cargoAndApron = 'Cargo & Apron';
  static const wasteYardCircuit = 'Waste Yard Circuit';

  /// Exact dashboard list: no more, no less.
  static const all = [
    terminalLoopA,
    cargoAndApron,
    wasteYardCircuit,
  ];

  /// Default 2-hour windows aligned with each seeded route id order.
  static const defaultShifts = [
    '10:00–12:00',
    '12:00–14:00',
    '14:00–16:00',
  ];
}

/// Collection routes — same names as the Wastech web dashboard Routes page.
/// Bin IDs match seed `route_stops`:
/// - Terminal Loop A → 1, 2, 3, 8, 13, 14
/// - Cargo & Apron → 9, 4, 5, 6, 15
/// - Waste Yard Circuit → 7, 12, 10, 11, 16
class DashboardRoutes {
  static const terminalLoopA = 'Terminal Loop A';
  static const cargoApron = 'Cargo & Apron';
  static const wasteYardCircuit = 'Waste Yard Circuit';

  /// Dashboard order (id 1 → 3). Names only — no shift/time suffixes.
  static const all = [
    terminalLoopA,
    cargoApron,
    wasteYardCircuit,
  ];
}

class DutyShift {
  const DutyShift(
    this.label, {
    required this.startHour,
    required this.endHour,
  });

  final String label;
  final int startHour;
  final int endHour;

  /// Compact label like "10–12" / "12–2".
  String get shortLabel {
    String hour(int h) {
      final h12 = h % 12 == 0 ? 12 : h % 12;
      return '$h12';
    }

    return '${hour(startHour)}–${hour(endHour)}';
  }

  String formatClock(int hour, [int minute = 0]) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final mm = minute.toString().padLeft(2, '0');
    return '${h12.toString().padLeft(2, '0')}:$mm $period';
  }

  String get windowStart => formatClock(startHour);
  String get windowEnd => formatClock(endHour);

  /// e.g. "10:00 AM – 12:00 PM"
  String get timingLine => '$windowStart – $windowEnd';
}

class DutyShifts {
  /// Two-hour collection windows the supervisor picks with the route.
  static const all = [
    DutyShift('10:00–12:00', startHour: 10, endHour: 12),
    DutyShift('12:00–14:00', startHour: 12, endHour: 14),
    DutyShift('14:00–16:00', startHour: 14, endHour: 16),
    DutyShift('16:00–18:00', startHour: 16, endHour: 18),
  ];

  static DutyShift byLabel(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return pickForNow();
    for (final shift in all) {
      if (shift.label == value || shift.shortLabel == value) return shift;
    }
    final timing = ShiftWindowMatch.tryParse(value);
    if (timing != null) {
      for (final shift in all) {
        if (shift.startHour == timing.$1 && shift.endHour == timing.$2) {
          return shift;
        }
      }
    }
    return pickForNow();
  }

  /// Prefer the window that covers "now", else a stable pick from the list.
  static DutyShift pickForNow({DateTime? at}) {
    final hour = (at ?? DateTime.now()).hour;
    for (final shift in all) {
      if (hour >= shift.startHour && hour < shift.endHour) return shift;
    }
    // Outside listed windows: morning → first, evening → last, else midday.
    if (hour < all.first.startHour) return all.first;
    if (hour >= all.last.endHour) return all.last;
    return all[hour % all.length];
  }
}

/// Parses "10:00–12:00", "10-12", "12–2" style labels into start/end hours.
class ShiftWindowMatch {
  static (int, int)? tryParse(String raw) {
    final parts = raw.split(RegExp(r'[–-]'));
    if (parts.length != 2) return null;
    int? hour(String part) {
      final trimmed = part.trim();
      final match = RegExp(r'^(\d{1,2})').firstMatch(trimmed);
      if (match == null) return null;
      var h = int.tryParse(match.group(1)!);
      if (h == null) return null;
      // "2" after noon windows often means 14:00 when paired with 12.
      if (h <= 7) h += 12;
      return h;
    }

    final start = hour(parts[0]);
    final end = hour(parts[1]);
    if (start == null || end == null) return null;
    return (start, end);
  }
}
