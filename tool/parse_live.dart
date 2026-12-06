import 'dart:convert';
import 'dart:io';
import 'package:qcollect_assessor/src/survey/survey_models.dart';

void main(List<String> args) {
  final path = args.isNotEmpty
      ? args.first
      : 'test/fixtures/road_site_check_surveyjs.json';
  final raw = File(path).readAsStringSync();
  final schema = SurveySchema.fromJsonString(raw);
  stdout.writeln('pages=${schema.pages.length}');
  stdout.writeln('fields=${schema.allFields.length}');
  for (final f in schema.allFields) {
    stdout.writeln('${f.id}|${f.type}|${f.label}|req=${f.required}|opts=${f.options}');
  }
}
