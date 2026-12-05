import 'package:qcollect_assessor/src/survey/survey_models.dart';

class RuntimeFieldState {
  const RuntimeFieldState({
    required this.hidden,
    required this.readOnly,
    required this.required,
    this.value,
  });

  final bool hidden;
  final bool readOnly;
  final bool required;
  final dynamic value;
}

bool _isEmpty(dynamic value) {
  if (value == null) return true;
  if (value is String && value.trim().isEmpty) return true;
  if (value is Iterable && value.isEmpty) return true;
  return false;
}

dynamic _normalise(dynamic value) =>
    value is String ? value.trim().toLowerCase() : value;

double? _number(dynamic value) =>
    value == null || '$value'.isEmpty ? null : double.tryParse('$value');

bool evaluateCondition(
  dynamic currentValue,
  String operator,
  dynamic expectedValue,
) {
  final current = _normalise(currentValue);
  final expected = _normalise(expectedValue);

  switch (operator) {
    case 'equals':
      return current == expected;
    case 'notEquals':
      return current != expected;
    case 'contains':
      if (currentValue is Iterable) {
        return currentValue.map(_normalise).contains(expected);
      }
      return '${current ?? ''}'.contains('${expected ?? ''}');
    case 'notContains':
      if (currentValue is Iterable) {
        return !currentValue.map(_normalise).contains(expected);
      }
      return !'${current ?? ''}'.contains('${expected ?? ''}');
    case 'greaterThan':
      final left = _number(currentValue);
      final right = _number(expectedValue);
      return left != null && right != null && left > right;
    case 'lessThan':
      final left = _number(currentValue);
      final right = _number(expectedValue);
      return left != null && right != null && left < right;
    case 'isEmpty':
      return _isEmpty(currentValue);
    case 'isNotEmpty':
      return !_isEmpty(currentValue);
    default:
      return false;
  }
}

RuntimeFieldState runtimeState(
  SurveyField field,
  Map<String, dynamic> answers,
) {
  final rules = field.logic.where((rule) => rule.enabled).toList();
  final hasShowLogic = rules.any((rule) => rule.action == 'show');

  var hidden = hasShowLogic ? true : field.hidden;
  var readOnly = field.readOnly;
  var required = field.required;
  dynamic value =
      answers.containsKey(field.id) ? answers[field.id] : field.defaultValue;

  for (final rule in rules) {
    final matches = evaluateCondition(
      answers[rule.sourceFieldId],
      rule.operator,
      rule.value,
    );
    if (!matches) continue;

    switch (rule.action) {
      case 'show':
        hidden = false;
      case 'hide':
        hidden = true;
      case 'enable':
        readOnly = false;
      case 'disable':
        readOnly = true;
      case 'require':
        required = true;
      case 'optional':
        required = false;
      case 'setValue':
        value = rule.targetValue;
    }
  }

  return RuntimeFieldState(
    hidden: hidden,
    readOnly: readOnly,
    required: required,
    value: value,
  );
}
