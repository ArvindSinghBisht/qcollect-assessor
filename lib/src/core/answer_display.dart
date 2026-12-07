import 'dart:convert';

/// Human-readable text for a survey answer value in History / review UIs.
String displayAnswerValue(dynamic value) {
  if (value == null || value == '') return 'Not answered';
  if (value is bool) return value ? 'Yes' : 'No';
  if (value is List) {
    if (value.isEmpty) return 'Not answered';
    return value.map(displayAnswerValue).join('\n');
  }
  if (value is Map) {
    // Photo/file answers also carry geotag keys — prefer the file label.
    final fileName = '${value['fileName'] ?? ''}'.trim();
    if (fileName.isNotEmpty) {
      final lat = value['latitude'];
      final lng = value['longitude'];
      if (lat != null && lng != null) {
        return '$fileName\nGeotag: $lat, $lng';
      }
      return fileName;
    }
    if (value.containsKey('latitude') && value.containsKey('longitude')) {
      return '${value['latitude']}, ${value['longitude']}'
          '${value['timestamp'] == null ? '' : '\n${value['timestamp']}'}';
    }
    return const JsonEncoder.withIndent('  ').convert(value);
  }
  return '$value';
}
