import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/survey/survey_models.dart';
import 'package:qcollect_assessor/src/widgets/survey_field_widget.dart';

void main() {
  testWidgets('SurveyJS elements render as fill fields', (tester) async {
    final fixture = File('test/fixtures/road_site_check_surveyjs.json');
    expect(fixture.existsSync(), isTrue,
        reason: 'checked-in Road Site Check SurveyJS fixture missing');
    final raw = fixture.readAsStringSync();
    final schema = SurveySchema.fromJsonString(raw);
    expect(schema.allFields.map((f) => f.id).toList(),
        containsAll(['site_name', 'notes', 'condition', 'weather']));

    final answers = <String, dynamic>{};
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(schema.title,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              for (final field in schema.allFields)
                DynamicSurveyField(
                  field: field,
                  value: answers[field.id],
                  error: null,
                  readOnly: false,
                  onChanged: (v) => answers[field.id] = v,
                  onMedia: (_) {},
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Site name'), findsWidgets);
    expect(find.textContaining('Notes'), findsWidgets);
    expect(find.textContaining('Road condition'), findsWidgets);
    expect(find.textContaining('Weather'), findsWidgets);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Fair'), findsOneWidget);
    expect(find.text('Poor'), findsOneWidget);
  });
}
