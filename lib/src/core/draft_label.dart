import 'dart:convert';

import 'package:qcollect_assessor/src/core/models.dart';

/// Prefer a human site/name answer so draft cards are distinguishable.
String? siteNameFromAnswers(Map<String, dynamic>? answers) {
  if (answers == null || answers.isEmpty) return null;

  const preferredKeys = <String>[
    'site_name',
    'siteName',
    'site',
    'location_name',
    'locationName',
  ];

  for (final key in preferredKeys) {
    final value = _stringify(answers[key]);
    if (value != null) return value;
  }

  for (final entry in answers.entries) {
    final key = entry.key.toLowerCase();
    if (key.contains('site') && key.contains('name')) {
      final value = _stringify(entry.value);
      if (value != null) return value;
    }
  }

  return null;
}

Map<String, dynamic> parseDraftAnswers(String raw) {
  if (raw.trim().isEmpty) return <String, dynamic>{};
  try {
    final parsed = jsonDecode(raw);
    if (parsed is Map) {
      final map = asMap(parsed);
      if (map['answers'] is Map) {
        return asMap(map['answers']);
      }
      return map;
    }
  } catch (_) {}
  return <String, dynamic>{};
}

String draftCardTitle({
  required String formName,
  String? siteName,
}) {
  final form = formName.trim().isEmpty ? 'Untitled form' : formName.trim();
  final site = siteName?.trim();
  if (site == null || site.isEmpty) return form;
  return '$form · $site';
}

String draftCardSubtitle({
  required String submissionId,
  String? siteName,
  bool includeSiteInSubtitle = true,
}) {
  final shortId = submissionId.length > 8
      ? submissionId.substring(0, 8)
      : submissionId;
  final site = siteName?.trim();
  if (!includeSiteInSubtitle || site == null || site.isEmpty) {
    return 'Draft $shortId';
  }
  return '$site · Draft $shortId';
}

String? _stringify(dynamic value) {
  if (value == null) return null;
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  if (value is num || value is bool) {
    return '$value';
  }
  return null;
}
