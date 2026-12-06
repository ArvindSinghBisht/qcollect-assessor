import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/survey/survey_models.dart';

void main() {
  test('live Road Site Check SurveyJS schema renders fields', () {
    final fixture = File('test/fixtures/road_site_check_surveyjs.json');
    expect(fixture.existsSync(), isTrue,
        reason: 'checked-in Road Site Check SurveyJS fixture missing');
    final raw = fixture.readAsStringSync();
    final schema = SurveySchema.fromJsonString(raw);
    expect(schema.allFields.length, greaterThanOrEqualTo(3));
    final ids = schema.allFields.map((f) => f.id).toList();
    expect(ids, contains('site_name'));
    expect(ids, contains('condition'));
    final site = schema.allFields.firstWhere((f) => f.id == 'site_name');
    expect(site.type, 'Text');
    expect(site.required, isTrue);
    final condition = schema.allFields.firstWhere((f) => f.id == 'condition');
    expect(condition.type, 'Radio group');
    expect(condition.options, containsAll(['Good', 'Fair', 'Poor']));
    // ignore: avoid_print
    print(schema.allFields.map((f) => '${f.id}:${f.type}:${f.label}').join(' | '));
  });
}
