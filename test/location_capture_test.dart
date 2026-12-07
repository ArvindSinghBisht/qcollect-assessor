import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/core/location_capture.dart';

void main() {
  test('0,0 is not a usable submission location', () {
    const bad = SubmissionLocation(latitude: 0, longitude: 0);
    expect(bad.isUsable, isFalse);
    expect(SubmissionLocation.fromAnswerMap(bad.toAnswerMap()), isNull);
  });

  test('real coordinates round-trip through answer map', () {
    final location = SubmissionLocation(
      latitude: 28.6139,
      longitude: 77.209,
      accuracy: 12,
    );
    expect(location.isUsable, isTrue);
    final parsed = SubmissionLocation.fromAnswerMap(location.toAnswerMap());
    expect(parsed?.latitude, 28.6139);
    expect(parsed?.longitude, 77.209);
    expect(parsed?.accuracy, 12);
  });

  test('locationFromAnswers prefers _submissionLocation over other maps', () {
    final answers = <String, dynamic>{
      'photo': {'latitude': 1.0, 'longitude': 2.0},
      submissionLocationAnswerKey: {
        'latitude': 28.6139,
        'longitude': 77.209,
      },
    };
    final parsed = locationFromAnswers(answers);
    expect(parsed?.latitude, 28.6139);
    expect(parsed?.longitude, 77.209);
  });

  test('locationFromAnswers ignores bare 0,0 maps', () {
    final answers = <String, dynamic>{
      submissionLocationAnswerKey: {'latitude': 0, 'longitude': 0},
      'notes': 'hello',
    };
    expect(locationFromAnswers(answers), isNull);
  });

  test('LocationCaptureException stringifies without Exception: prefix', () {
    const error = LocationCaptureException(
      'Location permission is blocked. Enable it in browser/site settings and try again.',
    );
    expect('$error', startsWith('Location permission is blocked'));
    expect('$error', isNot(contains('Exception:')));
  });
}
