import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/survey/survey_models.dart';

void main() {
  test('parses QCollect pages[].fields[] schema', () {
    final schema = SurveySchema.fromJsonString(jsonEncode({
      'title': 'Native',
      'version': 1,
      'pages': [
        {
          'id': 'page-1',
          'title': 'Page 1',
          'fields': [
            {'id': 'site_name', 'type': 'Text', 'label': 'Site name', 'required': true},
            {
              'id': 'condition',
              'type': 'Radio group',
              'label': 'Road condition',
              'options': ['Good', 'Fair', 'Poor'],
              'required': true,
            },
          ],
        }
      ],
    }));
    expect(schema.pages.single.fields, hasLength(2));
    expect(schema.pages.single.fields.first.id, 'site_name');
    expect(schema.pages.single.fields.first.type, 'Text');
    expect(schema.pages.single.fields[1].type, 'Radio group');
  });

  test('parses SurveyJS pages[].elements[] schema', () {
    final schema = SurveySchema.fromJsonString(jsonEncode({
      'title': 'Road Site Check',
      'pages': [
        {
          'name': 'page1',
          'elements': [
            {
              'type': 'text',
              'name': 'site_name',
              'title': 'Site name',
              'isRequired': true,
            },
            {'type': 'comment', 'name': 'notes', 'title': 'Notes'},
            {
              'type': 'radiogroup',
              'name': 'condition',
              'title': 'Road condition',
              'choices': ['Good', 'Fair', 'Poor'],
              'isRequired': true,
            },
            {
              'type': 'dropdown',
              'name': 'weather',
              'title': 'Weather',
              'choices': [
                {'value': 'clear', 'text': 'Clear'},
                {'value': 'rain', 'text': 'Rain'},
              ],
            },
          ],
        }
      ],
    }));
    final fields = schema.allFields;
    expect(fields, hasLength(4));
    expect(fields[0].id, 'site_name');
    expect(fields[0].type, 'Text');
    expect(fields[0].label, 'Site name');
    expect(fields[0].required, isTrue);
    expect(fields[1].type, 'Long text');
    expect(fields[2].type, 'Radio group');
    expect(fields[2].options, ['Good', 'Fair', 'Poor']);
    expect(fields[3].type, 'Dropdown');
    expect(fields[3].options, ['Clear', 'Rain']);
  });

  test('prefers fields over elements when both present', () {
    final schema = SurveySchema.fromJsonString(jsonEncode({
      'title': 'Both',
      'pages': [
        {
          'fields': [
            {'id': 'a', 'type': 'Text', 'label': 'A'},
          ],
          'elements': [
            {'type': 'text', 'name': 'b', 'title': 'B'},
          ],
        }
      ],
    }));
    expect(schema.allFields, hasLength(1));
    expect(schema.allFields.single.id, 'a');
  });
}
