import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wastech_field/models/models.dart';
import 'package:wastech_field/utils/app_dates.dart';

enum LocationFailure {
  none,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
}

class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    required this.capturedAt,
    this.siteName,
    this.available = true,
    this.failure = LocationFailure.none,
  });

  final double latitude;
  final double longitude;
  final DateTime capturedAt;
  final String? siteName;
  final bool available;
  final LocationFailure failure;

  String get timeLabel => AppDates.time(capturedAt);

  String get dateLabel => AppDates.friendly(capturedAt);

  /// Plain place name for the UI — no fence / in-out messaging.
  String get placeLabel {
    if (!available) return 'Location not available';
    if (siteName != null && siteName!.isNotEmpty) return siteName!;
    return 'Location saved';
  }

  String get statusLine {
    switch (failure) {
      case LocationFailure.serviceDisabled:
        return 'Turn on Location Services and try again';
      case LocationFailure.permissionDenied:
        return 'Allow location access to show your address';
      case LocationFailure.permissionDeniedForever:
        return 'Enable location in Settings to show your address';
      case LocationFailure.unavailable:
        return 'Could not get your location. Try again';
      case LocationFailure.none:
        if (!available) return 'Turn on GPS and try again';
        return 'GPS location saved';
    }
  }

  /// Clear copy for the punch-in location card.
  String get guidanceMessage {
    switch (failure) {
      case LocationFailure.serviceDisabled:
        return 'Location is turned off. Enable Location Services, then tap Retry.';
      case LocationFailure.permissionDenied:
        return 'Location permission denied. Allow location access to show your address.';
      case LocationFailure.permissionDeniedForever:
        return 'Location permission is off. Open Settings and enable location for this app.';
      case LocationFailure.unavailable:
        return 'Could not read your location. Check GPS and try again.';
      case LocationFailure.none:
        return available ? placeLabel : 'Location not available';
    }
  }

  bool get needsAppSettings =>
      failure == LocationFailure.permissionDeniedForever;

  bool get needsLocationSettings =>
      failure == LocationFailure.serviceDisabled;

  static LocationFix unavailable({
    required DateTime at,
    required LocationFailure failure,
  }) {
    return LocationFix(
      latitude: 0,
      longitude: 0,
      capturedAt: at,
      available: false,
      failure: failure,
    );
  }

  static LocationFix forPoint({
    required double latitude,
    required double longitude,
    required List<Site> sites,
    DateTime? at,
  }) {
    final capturedAt = at ?? DateTime.now();
    if (latitude == 0 && longitude == 0) {
      return LocationFix.unavailable(
        at: capturedAt,
        failure: LocationFailure.unavailable,
      );
    }
    Site? nearest;
    var nearestMeters = double.infinity;
    for (final site in sites) {
      final meters = Geolocator.distanceBetween(
        latitude,
        longitude,
        site.latitude,
        site.longitude,
      );
      if (meters < nearestMeters) {
        nearestMeters = meters;
        nearest = site;
      }
    }
    return LocationFix(
      latitude: latitude,
      longitude: longitude,
      capturedAt: capturedAt,
      siteName: nearest?.name,
      available: true,
    );
  }
}

class LocationService {
  static final Map<String, String> _addressCache = {};

  /// Reverse-geocode lat/lng into a street / area / city line.
  /// Falls back to nearest site name, then a short unavailable message.
  static Future<String> addressFor({
    required double? latitude,
    required double? longitude,
    List<Site> sites = const [],
  }) async {
    if (latitude == null ||
        longitude == null ||
        (latitude == 0 && longitude == 0)) {
      return 'Location not available';
    }
    final key =
        '${latitude.toStringAsFixed(5)},${longitude.toStringAsFixed(5)}';
    final cached = _addressCache[key];
    if (cached != null) return cached;

    final nearest = LocationFix.forPoint(
      latitude: latitude,
      longitude: longitude,
      sites: sites,
    );

    try {
      final places = await Geocoding().placemarkFromCoordinates(
        latitude,
        longitude,
      );
      if (places.isNotEmpty) {
        final line = _formatPlacemark(places.first);
        if (line.isNotEmpty) {
          _addressCache[key] = line;
          return line;
        }
      }
    } catch (_) {
      // Offline / platform geocoder unavailable — use site fallback.
    }

    final fallback = nearest.available && nearest.siteName != null
        ? nearest.siteName!
        : 'Address unavailable';
    _addressCache[key] = fallback;
    return fallback;
  }

  static String _formatPlacemark(Placemark place) {
    final streetParts = <String>[
      if ((place.subThoroughfare ?? '').trim().isNotEmpty)
        place.subThoroughfare!.trim(),
      if ((place.thoroughfare ?? '').trim().isNotEmpty)
        place.thoroughfare!.trim(),
    ];
    final street = streetParts.join(' ');
    final area = (place.subLocality ?? place.locality ?? '').trim();
    final city = (place.locality ?? place.subAdministrativeArea ?? '').trim();
    final parts = <String>[
      if (street.isNotEmpty) street,
      if (area.isNotEmpty && area != city) area,
      if (city.isNotEmpty) city,
      if ((place.administrativeArea ?? '').trim().isNotEmpty &&
          place.administrativeArea!.trim() != city)
        place.administrativeArea!.trim(),
    ];
    // Deduplicate while keeping order.
    final seen = <String>{};
    final unique = <String>[];
    for (final part in parts) {
      final key = part.toLowerCase();
      if (seen.add(key)) unique.add(part);
    }
    return unique.join(', ');
  }

  /// Request location permission if needed. Does not read GPS.
  static Future<LocationFailure> ensurePermission() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return LocationFailure.serviceDisabled;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return LocationFailure.permissionDenied;
    }
    if (permission == LocationPermission.deniedForever) {
      return LocationFailure.permissionDeniedForever;
    }
    return LocationFailure.none;
  }

  static Future<bool> openPermissionSettings() {
    return Geolocator.openAppSettings();
  }

  static Future<bool> openDeviceLocationSettings() {
    return Geolocator.openLocationSettings();
  }

  static Future<LocationFix> capture(List<Site> sites) async {
    final now = DateTime.now();
    try {
      final permissionFailure = await ensurePermission();
      if (permissionFailure != LocationFailure.none) {
        return LocationFix.unavailable(at: now, failure: permissionFailure);
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationFix.forPoint(
        latitude: position.latitude,
        longitude: position.longitude,
        sites: sites,
        at: now,
      );
    } catch (_) {
      return LocationFix.unavailable(
        at: now,
        failure: LocationFailure.unavailable,
      );
    }
  }

  /// Capture GPS and resolve a human-readable address when possible.
  static Future<(LocationFix fix, String address)> captureWithAddress(
    List<Site> sites,
  ) async {
    final fix = await capture(sites);
    if (!fix.available) {
      return (fix, fix.guidanceMessage);
    }
    final address = await addressFor(
      latitude: fix.latitude,
      longitude: fix.longitude,
      sites: sites,
    );
    return (fix, address);
  }
}
