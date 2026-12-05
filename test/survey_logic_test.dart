import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/survey/logic_engine.dart';
import 'package:qcollect_assessor/src/survey/survey_models.dart';
import 'package:qcollect_assessor/src/survey/validation_engine.dart';

void main() {
  test('show rule reveals target field when source matches', () {
    final field = SurveyField.fromJson({
      'id': 'target',
      'type': 'Text',
      'label': 'Target',
      'hidden': true,
      'logic': [
        {
          'id': 'rule-1',
          'enabled': true,
          'sourceFieldId': 'source',
          'operator': 'equals',
          'value': 'Yes',
          'action': 'show',
          'targetFieldId': 'target',
        }
      ],
    });
    final state = runtimeState(field, {'source': 'Yes'});
    expect(state.hidden, isFalse);
  });

  test('valuePresent treats empty collections as unanswered', () {
    expect(valuePresent(null), isFalse);
    expect(valuePresent(''), isFalse);
    expect(valuePresent(<dynamic>[]), isFalse);
    expect(valuePresent(<String, dynamic>{}), isFalse);
    expect(valuePresent('answer'), isTrue);
  });
}
