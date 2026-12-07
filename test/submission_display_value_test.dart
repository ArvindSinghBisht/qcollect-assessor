import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/core/answer_display.dart';

void main() {
  test('geotagged photo answer shows file name before coordinates', () {
    final text = displayAnswerValue({
      'fileName': 'scaled_test-photo.jpg',
      'fileType': 'image/jpeg',
      'latitude': 12.97,
      'longitude': 77.59,
    });
    expect(text, startsWith('scaled_test-photo.jpg'));
    expect(text, contains('Geotag: 12.97, 77.59'));
  });

  test('plain location answer still shows coordinates', () {
    expect(
      displayAnswerValue({'latitude': 12.97, 'longitude': 77.59}),
      '12.97, 77.59',
    );
  });

  test('empty map is serialized rather than Not answered', () {
    expect(displayAnswerValue(<String, dynamic>{}), isNot(equals('Not answered')));
  });
}
