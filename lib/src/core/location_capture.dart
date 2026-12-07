import 'package:geolocator/geolocator.dart';

/// User-facing GPS/permission failure. [toString] is the clean message only
/// (no `Exception:` prefix) so banners and snackbars can show it directly.
class LocationCaptureException implements Exception {
  const LocationCaptureException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Shared submission geotag helpers for Assessor fill/sync.
class SubmissionLocation {
  const SubmissionLocation({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final double? accuracy;
  final DateTime? capturedAt;

  bool get isUsable =>
      latitude.isFinite &&
      longitude.isFinite &&
      !(latitude == 0 && longitude == 0);

  Map<String, dynamic> toAnswerMap() => {
        'latitude': latitude,
        'longitude': longitude,
        if (accuracy != null) 'accuracy': accuracy,
        'capturedAt': (capturedAt ?? DateTime.now()).toIso8601String(),
      };

  static SubmissionLocation? fromAnswerMap(dynamic value) {
    if (value is! Map) return null;
    final latitude = double.tryParse('${value['latitude'] ?? ''}');
    final longitude = double.tryParse('${value['longitude'] ?? ''}');
    if (latitude == null || longitude == null) return null;
    final accuracy = double.tryParse('${value['accuracy'] ?? ''}');
    DateTime? capturedAt;
    final rawCaptured = value['capturedAt'];
    if (rawCaptured != null) {
      capturedAt = DateTime.tryParse('$rawCaptured');
    }
    final location = SubmissionLocation(
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      capturedAt: capturedAt,
    );
    return location.isUsable ? location : null;
  }
}

const submissionLocationAnswerKey = '_submissionLocation';

SubmissionLocation? locationFromAnswers(Map<String, dynamic> answers) {
  final preferred = SubmissionLocation.fromAnswerMap(
    answers[submissionLocationAnswerKey],
  );
  if (preferred != null) return preferred;

  for (final entry in answers.entries) {
    if (entry.key == submissionLocationAnswerKey) continue;
    final parsed = SubmissionLocation.fromAnswerMap(entry.value);
    if (parsed != null) return parsed;
  }
  return null;
}

/// Requests permission (if needed) and reads the current device position.
Future<SubmissionLocation> captureSubmissionLocation({
  bool highAccuracy = true,
  Duration timeLimit = const Duration(seconds: 25),
}) async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocationCaptureException(
      'Location services are disabled. Turn on GPS and try again.',
    );
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw const LocationCaptureException(
      'Location permission is required. Allow location and try again.',
    );
  }
  if (permission == LocationPermission.deniedForever) {
    throw const LocationCaptureException(
      'Location permission is blocked. Enable it in browser/site settings and try again.',
    );
  }

  final position = await Geolocator.getCurrentPosition(
    locationSettings: LocationSettings(
      accuracy: highAccuracy ? LocationAccuracy.high : LocationAccuracy.medium,
      timeLimit: timeLimit,
    ),
  );

  final location = SubmissionLocation(
    latitude: position.latitude,
    longitude: position.longitude,
    accuracy: position.accuracy,
    capturedAt: position.timestamp,
  );
  if (!location.isUsable) {
    throw const LocationCaptureException(
      'Could not read a valid GPS position. Try again.',
    );
  }
  return location;
}
