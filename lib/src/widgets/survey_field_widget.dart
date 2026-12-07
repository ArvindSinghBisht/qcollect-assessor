import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/survey/survey_models.dart';
import 'package:signature/signature.dart';

class DynamicSurveyField extends StatefulWidget {
  const DynamicSurveyField({
    super.key,
    required this.field,
    required this.value,
    required this.error,
    required this.readOnly,
    required this.onChanged,
    required this.onMedia,
    this.previewBytes,
  });

  final SurveyField field;
  final dynamic value;
  final String? error;
  final bool readOnly;
  final ValueChanged<dynamic> onChanged;
  final ValueChanged<LocalMedia> onMedia;
  final Uint8List? previewBytes;

  @override
  State<DynamicSurveyField> createState() => _DynamicSurveyFieldState();
}

class _DynamicSurveyFieldState extends State<DynamicSurveyField> {
  late final TextEditingController _controller;
  bool _capturing = false;
  String _captureError = '';
  Uint8List? _localBytes;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _textValue(widget.value));
    _localBytes = widget.previewBytes;
  }

  @override
  void didUpdateWidget(covariant DynamicSurveyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = _textValue(widget.value);
    if (_controller.text != next && !_controller.selection.isValid) {
      _controller.text = next;
    }
    // Always adopt the latest parent preview (resume hydrate / retake).
    if (widget.previewBytes != oldWidget.previewBytes) {
      _localBytes = widget.previewBytes;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _textValue(dynamic value) {
    if (value == null || value is Map || value is List) return '';
    return '$value';
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    if (field.isLayout) return _layoutField(context, field);

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: field.label,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              children: [
                if (field.required)
                  TextSpan(text: ' *', style: TextStyle(color: Colors.red.shade700)),
              ],
            ),
          ),
          const SizedBox(height: 9),
          _inputForField(context, field),
          if (field.help.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              field.help,
              style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
            ),
          ],
          if (_captureError.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(_captureError, style: TextStyle(fontSize: 12, color: Colors.red.shade700)),
          ],
          if (widget.error != null && widget.error!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(widget.error!, style: TextStyle(fontSize: 12, color: Colors.red.shade700)),
          ],
        ],
      ),
    );
  }

  Widget _layoutField(BuildContext context, SurveyField field) {
    if (field.type == 'Divider') {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Divider(),
      );
    }
    final heading = field.type == 'Heading' || field.type == 'Section';
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, top: 4),
      child: Container(
        width: double.infinity,
        padding: heading ? const EdgeInsets.all(14) : EdgeInsets.zero,
        decoration: heading
            ? BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              field.label,
              style: TextStyle(
                fontSize: heading ? 19 : 14,
                fontWeight: heading ? FontWeight.w900 : FontWeight.w500,
              ),
            ),
            if (field.help.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(field.help, style: TextStyle(color: Colors.blueGrey.shade600)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _inputForField(BuildContext context, SurveyField field) {
    switch (field.type) {
      case 'Long text':
        return TextField(
          controller: _controller,
          enabled: !widget.readOnly,
          minLines: 4,
          maxLines: 8,
          maxLength: field.maxLength,
          decoration: InputDecoration(hintText: field.placeholder),
          onChanged: widget.onChanged,
        );
      case 'Text':
      case 'Email':
      case 'Address':
        return TextField(
          controller: _controller,
          enabled: !widget.readOnly,
          keyboardType: field.type == 'Email' ? TextInputType.emailAddress : TextInputType.text,
          maxLength: field.maxLength,
          decoration: InputDecoration(hintText: field.placeholder),
          onChanged: widget.onChanged,
        );
      case 'Number':
      case 'Currency':
        return TextField(
          controller: _controller,
          enabled: !widget.readOnly,
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          decoration: InputDecoration(
            hintText: field.placeholder,
            prefixText: field.prefix.isEmpty ? null : field.prefix,
            suffixText: field.suffix.isEmpty ? null : field.suffix,
          ),
          onChanged: widget.onChanged,
        );
      case 'Dropdown':
        final current = widget.value == null || '${widget.value}'.isEmpty ? null : '${widget.value}';
        return DropdownButtonFormField<String>(
          initialValue: field.options.contains(current) ? current : null,
          items: field.options
              .map((option) => DropdownMenuItem(value: option, child: Text(option)))
              .toList(),
          onChanged: widget.readOnly ? null : widget.onChanged,
          decoration: const InputDecoration(hintText: 'Select an option'),
        );
      case 'Radio group':
        return RadioGroup<String>(
          groupValue: widget.value is String ? widget.value as String : null,
          onChanged: (value) {
            if (!widget.readOnly) widget.onChanged(value);
          },
          child: Column(
            children: field.options
                .map(
                  (option) => RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    title: Text(option),
                    value: option,
                    enabled: !widget.readOnly,
                  ),
                )
                .toList(),
          ),
        );
      case 'Checkbox':
        final selected = widget.value is List
            ? List<String>.from(widget.value as List)
            : <String>[];
        final options = field.options.isEmpty ? const ['Yes'] : field.options;
        return Column(
          children: options
              .map(
                (option) => CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(option),
                  value: selected.contains(option),
                  onChanged: widget.readOnly
                      ? null
                      : (checked) {
                          final next = [...selected];
                          checked == true ? next.add(option) : next.remove(option);
                          widget.onChanged(next.toSet().toList());
                        },
                ),
              )
              .toList(),
        );
      case 'Date':
        return InkWell(
          onTap: widget.readOnly ? null : () => _pickDate(context, field),
          child: InputDecorator(
            decoration: const InputDecoration(
              suffixIcon: Icon(Icons.calendar_month_outlined),
            ),
            child: Text(
              widget.value == null || '${widget.value}'.isEmpty
                  ? 'Select date'
                  : '${widget.value}',
            ),
          ),
        );
      case 'Rating':
        final current = int.tryParse('${widget.value ?? 0}') ?? 0;
        return Wrap(
          spacing: 2,
          children: List.generate(
            field.ratingScale,
            (index) {
              final rating = index + 1;
              return IconButton(
                onPressed: widget.readOnly ? null : () => widget.onChanged(rating),
                icon: Icon(
                  current >= rating ? Icons.star : Icons.star_border,
                  color: Colors.amber.shade700,
                ),
              );
            },
          ),
        );
      case 'NPS score':
        final current = int.tryParse('${widget.value ?? -1}') ?? -1;
        return Column(
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List.generate(
                11,
                (score) => ChoiceChip(
                  label: Text('$score'),
                  selected: current == score,
                  onSelected: widget.readOnly ? null : (_) => widget.onChanged(score),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text(field.npsMinLabel), Text(field.npsMaxLabel)],
            ),
          ],
        );
      case 'Matrix':
        return _matrix(field);
      case 'Live location':
        return _locationField(field);
      case 'Geotagged photo':
        return _photoField(field);
      case 'File upload':
        return _fileField(field);
      case 'Signature':
        return _signatureField(context, field);
      case 'Repeater':
        return _repeater(field);
      default:
        return TextField(
          controller: _controller,
          enabled: !widget.readOnly,
          decoration: InputDecoration(hintText: field.placeholder),
          onChanged: widget.onChanged,
        );
    }
  }

  Future<void> _pickDate(BuildContext context, SurveyField field) async {
    final now = DateTime.now();
    final current = DateTime.tryParse('${widget.value ?? ''}') ?? now;
    var first = DateTime.tryParse(field.minDate) ?? DateTime(2000);
    var last = DateTime.tryParse(field.maxDate) ?? DateTime(2100);
    if (field.disablePastDates && first.isBefore(DateTime(now.year, now.month, now.day))) {
      first = DateTime(now.year, now.month, now.day);
    }
    if (field.disableFutureDates && last.isAfter(DateTime(now.year, now.month, now.day))) {
      last = DateTime(now.year, now.month, now.day);
    }
    final safeInitial = current.isBefore(first) ? first : (current.isAfter(last) ? last : current);
    final date = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: first,
      lastDate: last,
    );
    if (date != null) widget.onChanged(DateFormat('yyyy-MM-dd').format(date));
  }

  Widget _matrix(SurveyField field) {
    final selected = widget.value is Map
        ? Map<String, dynamic>.from(widget.value as Map)
        : <String, dynamic>{};
    if (field.matrixRows.isEmpty || field.matrixColumns.isEmpty) {
      return const Text('Matrix configuration is incomplete.');
    }
    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(10),
        child: DataTable(
          columns: [
            const DataColumn(label: Text('')),
            ...field.matrixColumns.map((column) => DataColumn(label: Text(column.label))),
          ],
          rows: field.matrixRows
              .map(
                (row) => DataRow(
                  cells: [
                    DataCell(Text(row.label)),
                    ...field.matrixColumns.map(
                      (column) {
                        final checked = selected[row.id] == column.label;
                        return DataCell(
                          Semantics(
                            button: true,
                            checked: checked,
                            enabled: !widget.readOnly,
                            label: '${row.label}: ${column.label}',
                            child: InkWell(
                              onTap: widget.readOnly
                                  ? null
                                  : () {
                                      final next = {
                                        ...selected,
                                        row.id: column.label,
                                      };
                                      widget.onChanged(next);
                                    },
                              borderRadius: BorderRadius.circular(24),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(
                                  checked
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  color: checked
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.blueGrey,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _locationField(SurveyField field) {
    final map = widget.value is Map ? widget.value as Map : const {};
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.my_location),
            const SizedBox(width: 12),
            Expanded(
              child: map.containsKey('latitude')
                  ? Text(
                      '${map['latitude']}, ${map['longitude']}\nAccuracy ±${map['accuracy'] ?? '-'} m',
                    )
                  : const Text('Location not captured'),
            ),
            FilledButton.tonalIcon(
              onPressed: widget.readOnly || _capturing ? null : _captureLocation,
              icon: _capturing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.gps_fixed),
              label: const Text('Capture'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoField(SurveyField field) {
    final map = widget.value is Map ? widget.value as Map : const {};
    final path = '${map['_localPath'] ?? ''}';
    final hasPhoto = _hasLocalPreview(path);
    final fileName = '${map['fileName'] ?? ''}'.trim();
    final remoteUrl = '${map['url'] ?? map['photoUrl'] ?? map['fileUrl'] ?? map['previewUrl'] ?? ''}'.trim();
    final hasAttachedMeta = fileName.isNotEmpty || remoteUrl.isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasPhoto)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _localPreviewImage(path: path, height: 210, fit: BoxFit.cover),
              )
            else if (remoteUrl.startsWith('http'))
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  remoteUrl,
                  height: 210,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _photoPlaceholder(
                    title: fileName.isEmpty ? 'Photo attached' : fileName,
                    subtitle: 'Preview unavailable — retake or rechoose from gallery',
                  ),
                ),
              )
            else if (hasAttachedMeta)
              _photoPlaceholder(
                title: fileName.isEmpty ? 'Photo attached' : fileName,
                subtitle: remoteUrl.isNotEmpty
                    ? 'Preview unavailable — retake or rechoose from gallery'
                    : 'Attached from draft — retake only if you need a new photo',
              )
            else
              _photoPlaceholder(
                title: 'No photo captured',
                subtitle: null,
              ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: widget.readOnly || _capturing ? null : () => _capturePhoto(field),
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(hasPhoto || hasAttachedMeta ? 'Retake photo' : 'Open camera'),
            ),
            if (field.allowGalleryUpload && !field.requireCameraOnly) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: widget.readOnly ? null : () => _capturePhoto(field, gallery: true),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Choose from gallery'),
              ),
            ],
            if (fileName.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                fileName,
                style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade700),
              ),
            ],
            if (map.containsKey('latitude')) ...[
              const SizedBox(height: 8),
              Text(
                'Geotag: ${map['latitude']}, ${map['longitude']} · ±${map['accuracy'] ?? '-'} m',
                style: TextStyle(fontSize: 12, color: Colors.green.shade700),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _photoPlaceholder({required String title, String? subtitle}) {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              title == 'No photo captured' ? Icons.add_a_photo_outlined : Icons.image_outlined,
              size: 38,
            ),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _fileField(SurveyField field) {
    final map = widget.value is Map ? widget.value as Map : const {};
    final name = '${map['fileName'] ?? ''}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.attach_file),
            const SizedBox(width: 10),
            Expanded(child: Text(name.isEmpty ? 'No file selected' : name)),
            FilledButton.tonal(
              onPressed: widget.readOnly ? null : () => _pickFile(field),
              child: const Text('Choose'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _signatureField(BuildContext context, SurveyField field) {
    final map = widget.value is Map ? widget.value as Map : const {};
    final path = '${map['_localPath'] ?? ''}';
    final hasSignature = _hasLocalPreview(path);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasSignature)
              _localPreviewImage(path: path, height: 120, fit: BoxFit.contain)
            else
              const SizedBox(height: 80, child: Center(child: Text('No signature captured'))),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: widget.readOnly ? null : () => _captureSignature(context),
              icon: const Icon(Icons.draw_outlined),
              label: Text(path.isEmpty ? 'Capture signature' : 'Replace signature'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _repeater(SurveyField field) {
    final rows = widget.value is List
        ? List<Map<String, dynamic>>.from(
            (widget.value as List).map((item) => Map<String, dynamic>.from(item as Map)),
          )
        : <Map<String, dynamic>>[];
    final nested = field.repeaterFields.isEmpty
        ? const <SurveyField>[]
        : field.repeaterFields;
    final max = field.maxRepeats ?? 50;
    return Column(
      children: [
        ...List.generate(
          rows.length,
          (index) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Entry ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w800))),
                      IconButton(
                        onPressed: widget.readOnly
                            ? null
                            : () {
                                final next = [...rows]..removeAt(index);
                                widget.onChanged(next);
                              },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                  if (nested.isEmpty)
                    TextField(
                      enabled: !widget.readOnly,
                      decoration: const InputDecoration(labelText: 'Value'),
                      controller: TextEditingController(text: '${rows[index]['value'] ?? ''}'),
                      onChanged: (value) {
                        final next = [...rows];
                        next[index] = {...next[index], 'value': value};
                        widget.onChanged(next);
                      },
                    )
                  else
                    ...nested.map(
                      (nestedField) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextField(
                          enabled: !widget.readOnly,
                          decoration: InputDecoration(labelText: nestedField.label),
                          controller: TextEditingController(text: '${rows[index][nestedField.id] ?? ''}'),
                          onChanged: (value) {
                            final next = [...rows];
                            next[index] = {...next[index], nestedField.id: value};
                            widget.onChanged(next);
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: widget.readOnly || rows.length >= max
              ? null
              : () => widget.onChanged([...rows, <String, dynamic>{}]),
          icon: const Icon(Icons.add),
          label: const Text('Add entry'),
        ),
      ],
    );
  }

  Future<void> _captureLocation() async {
    setState(() {
      _capturing = true;
      _captureError = '';
    });
    try {
      final position = await _getPosition(highAccuracy: widget.field.highAccuracy);
      widget.onChanged({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracy': position.accuracy,
        'capturedAt': position.timestamp.toIso8601String(),
      });
    } catch (error) {
      setState(() => _captureError = '$error');
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _capturePhoto(SurveyField field, {bool gallery = false}) async {
    setState(() {
      _capturing = true;
      _captureError = '';
    });
    try {
      // Pick first so a slow/failed GPS prompt does not block capture.
      final image = await ImagePicker().pickImage(
        source: gallery ? ImageSource.gallery : ImageSource.camera,
        imageQuality: 88,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (image == null) return;
      Position? position;
      Object? geotagError;
      try {
        position = await _getPosition(highAccuracy: field.highAccuracy);
      } catch (error) {
        geotagError = error;
      }
      final bytes = await image.readAsBytes();
      final stored = await _persistBytes(
        bytes: bytes,
        sourcePath: image.path,
        originalName: image.name,
      );
      final media = LocalMedia(
        fieldId: field.id,
        path: stored.path,
        fileName: image.name,
        mimeType: image.mimeType ?? 'image/jpeg',
        sizeBytes: stored.size,
        bytes: stored.bytes,
        latitude: position?.latitude,
        longitude: position?.longitude,
      );
      if (mounted) {
        setState(() {
          _localBytes = stored.bytes;
          if (geotagError != null) {
            _captureError = field.geotagRequired
                ? 'Photo kept, but geotag failed: $geotagError'
                : 'Photo saved without geotag: $geotagError';
          }
        });
      }
      widget.onMedia(media);
      widget.onChanged({
        'fileName': image.name,
        'fileType': image.mimeType ?? 'image/jpeg',
        'size': stored.size,
        '_localPath': stored.path,
        if (position != null) 'latitude': position.latitude,
        if (position != null) 'longitude': position.longitude,
        if (position != null) 'accuracy': position.accuracy,
        'capturedAt': DateTime.now().toIso8601String(),
      });
    } catch (error) {
      setState(() => _captureError = '$error');
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _pickFile(SurveyField field) async {
    try {
      final allowed = field.allowedFileTypes
          .map((item) => item.replaceFirst('.', '').toLowerCase())
          .where((item) => item.isNotEmpty && !item.contains('/'))
          .toList();
      final result = await FilePicker.pickFiles(
        allowMultiple: false,
        withData: true,
        type: allowed.isEmpty ? FileType.any : FileType.custom,
        allowedExtensions: allowed.isEmpty ? null : allowed,
      );
      final picked = result?.files.single;
      if (picked == null) return;
      final pickedBytes = picked.bytes;
      if ((pickedBytes == null || pickedBytes.isEmpty) &&
          (picked.path == null || picked.path!.isEmpty)) {
        return;
      }
      if (field.maxFileSizeMB != null && picked.size / (1024 * 1024) > field.maxFileSizeMB!) {
        throw Exception('File size exceeds ${field.maxFileSizeMB} MB.');
      }
      Position? position;
      try {
        position = await _getPosition(highAccuracy: false);
      } catch (_) {}
      final bytes = pickedBytes ?? await File(picked.path!).readAsBytes();
      final stored = await _persistBytes(
        bytes: bytes,
        sourcePath: picked.path,
        originalName: picked.name,
      );
      final media = LocalMedia(
        fieldId: field.id,
        path: stored.path,
        fileName: picked.name,
        mimeType: _mimeType(p.extension(picked.name)),
        sizeBytes: stored.size,
        bytes: stored.bytes,
        latitude: position?.latitude,
        longitude: position?.longitude,
      );
      if (mounted) setState(() => _localBytes = stored.bytes);
      widget.onMedia(media);
      widget.onChanged({
        'fileName': picked.name,
        'fileType': media.mimeType,
        'size': stored.size,
        '_localPath': stored.path,
        'latitude': position?.latitude,
        'longitude': position?.longitude,
      });
    } catch (error) {
      setState(() => _captureError = '$error');
    }
  }

  Future<void> _captureSignature(BuildContext context) async {
    final controller = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Capture signature'),
        content: SizedBox(
          width: 420,
          height: 260,
          child: Column(
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(border: Border.all(color: Colors.blueGrey.shade200)),
                  child: Signature(controller: controller, backgroundColor: Colors.white),
                ),
              ),
              TextButton.icon(
                onPressed: controller.clear,
                icon: const Icon(Icons.clear),
                label: const Text('Clear'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Use signature')),
        ],
      ),
    );
    if (accepted != true || controller.isEmpty) {
      controller.dispose();
      return;
    }
    final bytes = await controller.toPngBytes();
    controller.dispose();
    if (bytes == null) return;
    final fileName = 'signature_${DateTime.now().millisecondsSinceEpoch}.png';
    final stored = await _persistBytes(bytes: bytes, originalName: fileName);
    final media = LocalMedia(
      fieldId: widget.field.id,
      path: stored.path,
      fileName: fileName,
      mimeType: 'image/png',
      sizeBytes: stored.size,
      bytes: stored.bytes,
    );
    if (mounted) setState(() => _localBytes = stored.bytes);
    widget.onMedia(media);
    widget.onChanged({
      'fileName': fileName,
      'fileType': 'image/png',
      'size': stored.size,
      '_localPath': stored.path,
      'capturedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<Position> _getPosition({required bool highAccuracy}) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Location services are disabled.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      throw Exception('Location permission is required.');
    }
    return Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: highAccuracy ? LocationAccuracy.high : LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 25),
      ),
    );
  }

  bool _hasLocalPreview(String path) {
    if (_localBytes != null && _localBytes!.isNotEmpty) return true;
    if (kIsWeb || path.isEmpty) return false;
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  Widget _localPreviewImage({
    required String path,
    required double height,
    required BoxFit fit,
  }) {
    if (_localBytes != null && _localBytes!.isNotEmpty) {
      return Image.memory(_localBytes!, height: height, fit: fit);
    }
    return Image.file(File(path), height: height, fit: fit);
  }

  Future<Directory> _mediaDirectory() async {
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory(p.join(root.path, 'qcollect_media'));
    if (!await directory.exists()) await directory.create(recursive: true);
    return directory;
  }

  Future<({String path, Uint8List bytes, int size})> _persistBytes({
    required Uint8List bytes,
    String? sourcePath,
    required String originalName,
  }) async {
    if (kIsWeb) {
      // path_provider / dart:io File persistence is unavailable on web.
      return (path: '', bytes: bytes, size: bytes.length);
    }
    final directory = await _mediaDirectory();
    final safeName = originalName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final target = p.join(
      directory.path,
      '${DateTime.now().microsecondsSinceEpoch}_$safeName',
    );
    if (sourcePath != null && sourcePath.isNotEmpty) {
      try {
        final copied = await File(sourcePath).copy(target);
        return (path: copied.path, bytes: bytes, size: await copied.length());
      } catch (_) {
        // Fall through to write bytes when the picker path is not copyable.
      }
    }
    final file = File(target);
    await file.writeAsBytes(bytes, flush: true);
    return (path: file.path, bytes: bytes, size: bytes.length);
  }

  String _mimeType(String extension) {
    switch (extension.toLowerCase()) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.pdf':
        return 'application/pdf';
      case '.doc':
        return 'application/msword';
      case '.docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      default:
        return 'application/octet-stream';
    }
  }
}
