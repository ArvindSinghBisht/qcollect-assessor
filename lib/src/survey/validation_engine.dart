import 'package:qcollect_assessor/src/survey/logic_engine.dart';
import 'package:qcollect_assessor/src/survey/survey_models.dart';

bool valuePresent(dynamic value) {
  if (value == null) return false;
  if (value is String) return value.trim().isNotEmpty;
  if (value is Map) return value.isNotEmpty;
  if (value is Iterable) return value.isNotEmpty;
  return true;
}

String? validateField(
  SurveyField field,
  Map<String, dynamic> answers,
) {
  if (field.isLayout) return null;

  final state = runtimeState(field, answers);
  if (state.hidden) return null;

  final value = state.value ?? answers[field.id];
  if (state.required && !valuePresent(value)) {
    return '${field.label} is required.';
  }
  if (!valuePresent(value)) return null;

  if (field.type == 'Email') {
    final pattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!pattern.hasMatch('$value'.trim())) {
      return 'Please enter a valid email address.';
    }
  }

  if (const ['Text', 'Long text', 'Address'].contains(field.type)) {
    final text = '$value'.trim();
    if (field.minLength != null && text.length < field.minLength!) {
      return 'Minimum ${field.minLength} characters required.';
    }
    if (field.maxLength != null && text.length > field.maxLength!) {
      return 'Maximum ${field.maxLength} characters allowed.';
    }
    if (field.regex.isNotEmpty) {
      try {
        if (!RegExp(field.regex).hasMatch(text)) {
          return 'Value does not match the required format.';
        }
      } catch (_) {
        return 'Invalid regex configured for this field.';
      }
    }
  }

  if (const ['Number', 'Currency', 'Rating', 'NPS score']
      .contains(field.type)) {
    final number = double.tryParse('$value');
    if (number == null) return 'Please enter a valid number.';
    if (field.min != null && number < field.min!) {
      return 'Value must be at least ${field.min}.';
    }
    if (field.max != null && number > field.max!) {
      return 'Value must not exceed ${field.max}.';
    }
  }

  if (field.type == 'Date') {
    final selected = DateTime.tryParse('$value');
    if (selected == null) return 'Please select a valid date.';
    final date = DateTime(selected.year, selected.month, selected.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final minDate = DateTime.tryParse(field.minDate);
    final maxDate = DateTime.tryParse(field.maxDate);
    if (minDate != null && date.isBefore(minDate)) {
      return 'Date must be on or after ${field.minDate}.';
    }
    if (maxDate != null && date.isAfter(maxDate)) {
      return 'Date must be on or before ${field.maxDate}.';
    }
    if (field.disablePastDates && date.isBefore(today)) {
      return 'Past dates are not allowed.';
    }
    if (field.disableFutureDates && date.isAfter(today)) {
      return 'Future dates are not allowed.';
    }
  }

  if (field.type == 'Live location' && state.required) {
    final map = value is Map ? value : const {};
    if (!map.containsKey('latitude') || !map.containsKey('longitude')) {
      return 'Location is required.';
    }
  }

  if (field.type == 'Geotagged photo') {
    final map = value is Map ? value : const {};
    if (state.required && !map.containsKey('fileName')) {
      return 'Photo is required.';
    }
    if (field.geotagRequired &&
        (!map.containsKey('latitude') || !map.containsKey('longitude'))) {
      return 'Geotag is required with the photo.';
    }
  }

  if (field.type == 'File upload' && value is Map) {
    final fileName = '${value['fileName'] ?? ''}';
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    final fileType = '${value['fileType'] ?? value['mimeType'] ?? ''}'.toLowerCase();
    if (field.allowedFileTypes.isNotEmpty &&
        extension.isNotEmpty &&
        !_fileTypeAllowed(
          extension: extension,
          mimeType: fileType,
          allowed: field.allowedFileTypes,
        )) {
      return 'Only ${field.allowedFileTypes.join(', ')} files are allowed.';
    }
    final size = int.tryParse(
          '${value['size'] ?? value['sizeBytes'] ?? 0}',
        ) ??
        0;
    if (field.maxFileSizeMB != null &&
        size / (1024 * 1024) > field.maxFileSizeMB!) {
      return 'File size must not exceed ${field.maxFileSizeMB} MB.';
    }
  }

  if (field.type == 'Matrix' && state.required) {
    final selected = value is Map ? value : const {};
    if (field.matrixRows.any((row) => !selected.containsKey(row.id))) {
      return 'Please answer every matrix row.';
    }
  }

  if (field.type == 'Repeater' && state.required) {
    final rows = value is List ? value : const [];
    if (rows.isEmpty) {
      return '${field.label} requires at least one entry.';
    }
  }

  return null;
}

bool _fileTypeAllowed({
  required String extension,
  required String mimeType,
  required List<String> allowed,
}) {
  for (final raw in allowed) {
    final item = raw.trim().toLowerCase();
    if (item.isEmpty) continue;
    if (item.contains('/')) {
      if (item.endsWith('/*')) {
        final prefix = item.substring(0, item.length - 1); // keep trailing /
        if (mimeType.startsWith(prefix)) return true;
        if (item.startsWith('image/') &&
            const {'jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'bmp'}
                .contains(extension)) {
          return true;
        }
        if (item.startsWith('application/') && extension == 'pdf') {
          return true;
        }
      } else if (mimeType == item) {
        return true;
      }
      continue;
    }
    final ext = item.startsWith('.') ? item.substring(1) : item;
    if (extension == ext) return true;
  }
  return false;
}

Map<String, String> validateSurvey(
  SurveySchema schema,
  Map<String, dynamic> answers,
) {
  final errors = <String, String>{};
  for (final field in schema.allFields) {
    final error = validateField(field, answers);
    if (error != null) errors[field.id] = error;
  }
  return errors;
}
