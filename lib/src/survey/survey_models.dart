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
    int? intValue(dynamic value) =>
        value == null ? null : int.tryParse('$value');
    double? doubleValue(dynamic value) =>
        value == null ? null : double.tryParse('$value');

    return SurveyField(
      id: '${json['id'] ?? ''}',
      type: '${json['type'] ?? 'Text'}',
      label: '${json['label'] ?? 'Untitled field'}',
      placeholder: '${json['placeholder'] ?? ''}',
      help: '${json['help'] ?? json['helpText'] ?? ''}',
      required: json['required'] == true,
      readOnly: json['readOnly'] == true,
      hidden: json['hidden'] == true,
      defaultValue: json['defaultValue'],
      options: asList(json['options']).map((item) => '$item').toList(),
      minLength: intValue(json['minLength']),
      maxLength: intValue(json['maxLength']),
      regex: '${json['regex'] ?? ''}',
      min: doubleValue(json['min']),
      max: doubleValue(json['max']),
      step: doubleValue(json['step']),
      prefix: '${json['prefix'] ?? ''}',
      suffix: '${json['suffix'] ?? ''}',
      minDate: '${json['minDate'] ?? ''}',
      maxDate: '${json['maxDate'] ?? ''}',
      disablePastDates: json['disablePastDates'] == true,
      disableFutureDates: json['disableFutureDates'] == true,
      allowedFileTypes: asList(json['allowedFileTypes'])
          .map((item) => '$item')
          .toList(),
      maxFileSizeMB: doubleValue(json['maxFileSizeMB']),
      multipleFiles: json['multipleFiles'] == true,
      ratingScale: intValue(json['ratingScale']) ?? 5,
      npsMinLabel: '${json['npsMinLabel'] ?? 'Not likely'}',
      npsMaxLabel: '${json['npsMaxLabel'] ?? 'Very likely'}',
      matrixRows: asList(json['matrixRows'])
          .map((item) => MatrixItem.fromJson(asMap(item)))
          .toList(),
      matrixColumns: asList(json['matrixColumns'])
          .map((item) => MatrixItem.fromJson(asMap(item)))
          .toList(),
      repeaterFields: asList(json['repeaterFields'])
          .map((item) => SurveyField.fromJson(asMap(item)))
          .toList(),
      minRepeats: intValue(json['minRepeats']),
      maxRepeats: intValue(json['maxRepeats']),
      highAccuracy: json['highAccuracy'] == true,
      geotagRequired: json['geotagRequired'] == true,
      includeTimestamp: json['includeTimestamp'] == true,
      allowGalleryUpload: json['allowGalleryUpload'] == true,
      requireCameraOnly: json['requireCameraOnly'] == true,
      logic: asList(json['logic'])
          .map((item) => SurveyLogicRule.fromJson(asMap(item)))
          .toList(),
    );
  }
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
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? 'Page'}',
      description: '${json['description'] ?? ''}',
      fields: asList(json['fields'])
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
