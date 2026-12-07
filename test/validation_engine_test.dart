import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/survey/survey_models.dart';
import 'package:qcollect_assessor/src/survey/validation_engine.dart';

void main() {
  test('required field is rejected when empty', () {
    final field = SurveyField.fromJson({
      'id': 'name',
      'type': 'Text',
      'label': 'Name',
      'required': true,
    });
    expect(validateField(field, const {}), contains('required'));
  });

  test('email field validates format', () {
    final field = SurveyField.fromJson({
      'id': 'email',
      'type': 'Email',
      'label': 'Email',
    });
    expect(validateField(field, {'email': 'not-an-email'}), isNotNull);
    expect(validateField(field, {'email': 'assessor@example.com'}), isNull);
  });

  test('number min and max are enforced', () {
    final field = SurveyField.fromJson({
      'id': 'count',
      'type': 'Number',
      'label': 'Count',
      'min': 1,
      'max': 10,
    });
    expect(validateField(field, {'count': '0'}), isNotNull);
    expect(validateField(field, {'count': '5'}), isNull);
    expect(validateField(field, {'count': '11'}), isNotNull);
  });

  test('file upload accepts mime wildcards like image/*', () {
    final field = SurveyField.fromJson({
      'id': 'extra_file',
      'type': 'File upload',
      'label': 'Extra evidence file',
      'allowedFileTypes': ['image/*', 'application/pdf'],
      'maxFileSizeMB': 5,
    });
    expect(
      validateField(field, {
        'extra_file': {
          'fileName': 'site.jpg',
          'fileType': 'image/jpeg',
          'size': 1200,
        },
      }),
      isNull,
    );
    expect(
      validateField(field, {
        'extra_file': {
          'fileName': 'notes.txt',
          'fileType': 'text/plain',
          'size': 20,
        },
      }),
      isNotNull,
    );
  });
}
