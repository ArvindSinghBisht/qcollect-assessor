import 'dart:convert';

import 'package:qcollect_assessor/src/core/models.dart';

class SurveyLogicRule {
  const SurveyLogicRule({
    required this.id,
    required this.enabled,
    required this.sourceFieldId,
    required this.operator,
    required this.value,
    required this.action,
    required this.targetFieldId,
    required this.targetValue,
  });

  final String id;
  final bool enabled;
  final String sourceFieldId;
  final String operator;
  final dynamic value;
  final String action;
  final String targetFieldId;
  final dynamic targetValue;

  factory SurveyLogicRule.fromJson(Map<String, dynamic> json) {
    return SurveyLogicRule(
      id: '${json['id'] ?? ''}',
      enabled: json['enabled'] != false,
      sourceFieldId: '${json['sourceFieldId'] ?? ''}',
      operator: '${json['operator'] ?? 'equals'}',
      value: json['value'],
      action: '${json['action'] ?? 'show'}',
      targetFieldId: '${json['targetFieldId'] ?? ''}',
      targetValue: json['targetValue'],
    );
  }
}

class MatrixItem {
  const MatrixItem({required this.id, required this.label});
  final String id;
  final String label;

  factory MatrixItem.fromJson(Map<String, dynamic> json) {
    return MatrixItem(
      id: '${json['id'] ?? ''}',
      label: '${json['label'] ?? ''}',
    );
  }
}

class SurveyField {
  const SurveyField({
    required this.id,
    required this.type,
    required this.label,
    required this.placeholder,
    required this.help,
    required this.required,
    required this.readOnly,
    required this.hidden,
    required this.defaultValue,
    required this.options,
    required this.minLength,
    required this.maxLength,
    required this.regex,
    required this.min,
    required this.max,
    required this.step,
    required this.prefix,
    required this.suffix,
    required this.minDate,
    required this.maxDate,
    required this.disablePastDates,
    required this.disableFutureDates,
    required this.allowedFileTypes,
    required this.maxFileSizeMB,
    required this.multipleFiles,
    required this.ratingScale,
    required this.npsMinLabel,
    required this.npsMaxLabel,
    required this.matrixRows,
    required this.matrixColumns,
    required this.repeaterFields,
    required this.minRepeats,
    required this.maxRepeats,
    required this.highAccuracy,
    required this.geotagRequired,
    required this.includeTimestamp,
    required this.allowGalleryUpload,
    required this.requireCameraOnly,
    required this.logic,
  });

  final String id;
  final String type;
  final String label;
  final String placeholder;
  final String help;
  final bool required;
  final bool readOnly;
  final bool hidden;
  final dynamic defaultValue;
  final List<String> options;
  final int? minLength;
  final int? maxLength;
  final String regex;
  final double? min;
  final double? max;
  final double? step;
  final String prefix;
  final String suffix;
  final String minDate;
  final String maxDate;
  final bool disablePastDates;
  final bool disableFutureDates;
  final List<String> allowedFileTypes;
  final double? maxFileSizeMB;
  final bool multipleFiles;
  final int ratingScale;
  final String npsMinLabel;
  final String npsMaxLabel;
  final List<MatrixItem> matrixRows;
  final List<MatrixItem> matrixColumns;
  final List<SurveyField> repeaterFields;
  final int? minRepeats;
  final int? maxRepeats;
  final bool highAccuracy;
  final bool geotagRequired;
  final bool includeTimestamp;
  final bool allowGalleryUpload;
  final bool requireCameraOnly;
  final List<SurveyLogicRule> logic;

  bool get isLayout => const [
        'Heading',
        'Paragraph',
        'Divider',
        'Section',
        'Columns',
        'Tabs',
      ].contains(type);

  factory SurveyField.fromJson(Map<String, dynamic> json) {
    final normalized = normalizeSurveyFieldJson(json);
    int? intValue(dynamic value) =>
        value == null ? null : int.tryParse('$value');
    double? doubleValue(dynamic value) =>
        value == null ? null : double.tryParse('$value');

    return SurveyField(
      id: '${normalized['id'] ?? ''}',
      type: '${normalized['type'] ?? 'Text'}',
      label: '${normalized['label'] ?? 'Untitled field'}',
      placeholder: '${normalized['placeholder'] ?? ''}',
      help: '${normalized['help'] ?? normalized['helpText'] ?? ''}',
      required: normalized['required'] == true,
      readOnly: normalized['readOnly'] == true,
      hidden: normalized['hidden'] == true,
      defaultValue: normalized['defaultValue'],
      options: asList(normalized['options']).map((item) => '$item').toList(),
      minLength: intValue(normalized['minLength']),
      maxLength: intValue(normalized['maxLength']),
      regex: '${normalized['regex'] ?? ''}',
      min: doubleValue(normalized['min']),
      max: doubleValue(normalized['max']),
      step: doubleValue(normalized['step']),
      prefix: '${normalized['prefix'] ?? ''}',
      suffix: '${normalized['suffix'] ?? ''}',
      minDate: '${normalized['minDate'] ?? ''}',
      maxDate: '${normalized['maxDate'] ?? ''}',
      disablePastDates: normalized['disablePastDates'] == true,
      disableFutureDates: normalized['disableFutureDates'] == true,
      allowedFileTypes: asList(normalized['allowedFileTypes'])
          .map((item) => '$item')
          .toList(),
      maxFileSizeMB: doubleValue(normalized['maxFileSizeMB']),
      multipleFiles: normalized['multipleFiles'] == true,
      ratingScale: intValue(normalized['ratingScale']) ?? 5,
      npsMinLabel: '${normalized['npsMinLabel'] ?? 'Not likely'}',
      npsMaxLabel: '${normalized['npsMaxLabel'] ?? 'Very likely'}',
      matrixRows: asList(normalized['matrixRows'])
          .map((item) => MatrixItem.fromJson(asMap(item)))
          .toList(),
      matrixColumns: asList(normalized['matrixColumns'])
          .map((item) => MatrixItem.fromJson(asMap(item)))
          .toList(),
      repeaterFields: asList(normalized['repeaterFields'])
          .map((item) => SurveyField.fromJson(asMap(item)))
          .toList(),
      minRepeats: intValue(normalized['minRepeats']),
      maxRepeats: intValue(normalized['maxRepeats']),
      highAccuracy: normalized['highAccuracy'] == true,
      geotagRequired: normalized['geotagRequired'] == true,
      includeTimestamp: normalized['includeTimestamp'] == true,
      allowGalleryUpload: normalized['allowGalleryUpload'] == true,
      requireCameraOnly: normalized['requireCameraOnly'] == true,
      logic: asList(normalized['logic'])
          .map((item) => SurveyLogicRule.fromJson(asMap(item)))
          .toList(),
    );
  }
}

/// Accept QCollect (`fields`) and SurveyJS (`elements`) page payloads.
List<dynamic> pageFieldItems(Map<String, dynamic> json) {
  final fields = asList(json['fields']);
  if (fields.isNotEmpty) return fields;
  return asList(json['elements']);
}

/// Map SurveyJS element types / keys onto the QCollect field shape.
Map<String, dynamic> normalizeSurveyFieldJson(Map<String, dynamic> json) {
  final out = Map<String, dynamic>.from(json);
  final rawType = '${json['type'] ?? 'Text'}';
  final looksSurveyJs = json.containsKey('name') ||
      json.containsKey('title') ||
      json.containsKey('isRequired') ||
      json.containsKey('choices') ||
      _surveyJsTypes.contains(rawType);

  if (looksSurveyJs) {
    out['id'] = '${json['id'] ?? json['name'] ?? ''}';
    if ('${out['id']}'.isEmpty) {
      out['id'] = 'field-${rawType.hashCode.abs()}';
    }
    out['label'] =
        '${json['label'] ?? json['title'] ?? json['name'] ?? 'Untitled field'}';
    out['required'] = json['required'] == true || json['isRequired'] == true;
    out['placeholder'] =
        '${json['placeholder'] ?? json['placeHolder'] ?? ''}';
    out['help'] =
        '${json['help'] ?? json['helpText'] ?? json['description'] ?? ''}';
    out['type'] = mapSurveyJsType(rawType);
    out['options'] = _coerceOptions(json['options'] ?? json['choices']);
    if (json['defaultValue'] == null && json['default'] != null) {
      out['defaultValue'] = json['default'];
    }
    if (json['rateMax'] != null) {
      out['ratingScale'] = json['rateMax'];
    }
  } else {
    out['id'] = '${json['id'] ?? json['name'] ?? ''}';
    out['label'] = '${json['label'] ?? json['title'] ?? 'Untitled field'}';
    if (json['options'] == null && json['choices'] != null) {
      out['options'] = _coerceOptions(json['choices']);
    }
    if (json['required'] != true && json['isRequired'] == true) {
      out['required'] = true;
    }
  }

  return out;
}

const _surveyJsTypes = {
  'text',
  'comment',
  'radiogroup',
  'checkbox',
  'dropdown',
  'tagbox',
  'boolean',
  'rating',
  'ranking',
  'file',
  'image',
  'imagepicker',
  'signaturepad',
  'expression',
  'html',
  'matrix',
  'matrixdropdown',
  'matrixdynamic',
  'multipletext',
  'paneldynamic',
  'panel',
};

String mapSurveyJsType(String raw) {
  switch (raw) {
    case 'text':
      return 'Text';
    case 'comment':
      return 'Long text';
    case 'radiogroup':
      return 'Radio group';
    case 'checkbox':
    case 'tagbox':
      return 'Checkbox';
    case 'dropdown':
      return 'Dropdown';
    case 'boolean':
      return 'Checkbox';
    case 'rating':
    case 'ranking':
      return 'Rating';
    case 'file':
    case 'image':
    case 'imagepicker':
      return 'File upload';
    case 'signaturepad':
      return 'Signature';
    case 'matrix':
    case 'matrixdropdown':
    case 'matrixdynamic':
      return 'Matrix';
    case 'html':
      return 'Paragraph';
    case 'expression':
      return 'Text';
    case 'panel':
    case 'paneldynamic':
      return 'Section';
    case 'multipletext':
      return 'Long text';
    default:
      return raw.isEmpty ? 'Text' : raw;
  }
}

List<dynamic> _coerceOptions(dynamic raw) {
  return asList(raw).map((item) {
    if (item is Map) {
      final map = asMap(item);
      final text = map['text'] ?? map['label'] ?? map['value'] ?? item;
      return '$text';
    }
    return '$item';
  }).toList();
}

class SurveyPage {
  const SurveyPage({
    required this.id,
    required this.title,
    required this.description,
    required this.fields,
  });

  final String id;
  final String title;
  final String description;
  final List<SurveyField> fields;

  factory SurveyPage.fromJson(Map<String, dynamic> json) {
    return SurveyPage(
      id: '${json['id'] ?? json['name'] ?? ''}',
      title: '${json['title'] ?? json['name'] ?? 'Page'}',
      description: '${json['description'] ?? ''}',
      fields: pageFieldItems(json)
          .map((item) => SurveyField.fromJson(asMap(item)))
          .toList(),
    );
  }
}

class SurveySchema {
  const SurveySchema({
    required this.title,
    required this.description,
    required this.version,
    required this.pages,
  });

  final String title;
  final String description;
  final int version;
  final List<SurveyPage> pages;

  List<SurveyField> get allFields =>
      pages.expand((page) => page.fields).toList();

  factory SurveySchema.fromJsonString(
    String value, {
    String fallbackTitle = 'Assigned form',
  }) {
    try {
      final json = asMap(jsonDecode(value));
      final pages = asList(json['pages'])
          .map((item) => SurveyPage.fromJson(asMap(item)))
          .toList();
      return SurveySchema(
        title: '${json['title'] ?? fallbackTitle}',
        description: '${json['description'] ?? ''}',
        version: int.tryParse('${json['version'] ?? 1}') ?? 1,
        pages: pages.isEmpty
            ? const [
                SurveyPage(
                  id: 'page-1',
                  title: 'Page 1',
                  description: '',
                  fields: [],
                ),
              ]
            : pages,
      );
    } catch (_) {
      return SurveySchema(
        title: fallbackTitle,
        description: '',
        version: 1,
        pages: const [
          SurveyPage(
            id: 'page-1',
            title: 'Page 1',
            description: '',
            fields: [],
          ),
        ],
      );
    }
  }
}
