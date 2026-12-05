import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/survey/logic_engine.dart';
import 'package:qcollect_assessor/src/survey/survey_models.dart';
import 'package:qcollect_assessor/src/survey/validation_engine.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';
import 'package:qcollect_assessor/src/widgets/survey_field_widget.dart';
import 'package:uuid/uuid.dart';

class FormFillScreen extends StatefulWidget {
  const FormFillScreen({super.key, required this.form, this.draft});

  final AssignedForm form;
  final LocalDraft? draft;

  @override
  State<FormFillScreen> createState() => _FormFillScreenState();
}

class _FormFillScreenState extends State<FormFillScreen> {
  PublishedSurvey? _survey;
  SurveySchema? _schema;
  Map<String, dynamic> _answers = {};
  List<LocalMedia> _media = [];
  Map<String, String> _errors = {};
  int _pageIndex = 0;
  bool _loading = true;
  bool _saving = false;String _draftId = '';
DateTime? _createdAt;
String _serverSubmissionId = '';
bool _initialised = false;

  @override
void initState() {
  super.initState();
}

@override
void didChangeDependencies() {
  super.didChangeDependencies();

  if (!_initialised) {
    _initialised = true;
    unawaited(_initialise());
  }
}

  Future<void> _initialise() async {
    final state = AppScope.of(context);
    try {
      final existing = widget.draft;
      if (existing != null) {
        _draftId = existing.id;
        _createdAt = existing.createdAt;
        _serverSubmissionId = existing.serverSubmissionId;
        _answers = Map<String, dynamic>.from(existing.answers);
        _media = [...existing.media];
        _survey = PublishedSurvey(
          formId: existing.formId,
          projectId: existing.projectId,
          formName: existing.formName,
          version: 1,
          surveyJson: existing.surveyJson,
        );
      } else {
        _survey = await state.forms.getSurvey(
          formId: widget.form.formId,
          projectId: state.selectedProject!.projectId,
        );
      }
      _schema = SurveySchema.fromJsonString(
        _survey!.surveyJson,
        fallbackTitle: _survey!.formName,
      );
      unawaited(_captureSubmissionLocation());
    } catch (error) {
      if (mounted) showAppMessage(context, '$error', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _captureSubmissionLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return;
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      _answers['_submissionLocation'] = {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracy': position.accuracy,
      };
    } catch (_) {}
  }

  void _setAnswer(String fieldId, dynamic value) {
    setState(() {
      _answers = {..._answers, fieldId: value};
      _errors.remove(fieldId);
    });
  }

  void _setMedia(LocalMedia media) {
    setState(() {
      _media = [
        ..._media.where((item) => item.fieldId != media.fieldId),
        media,
      ];
    });
  }

  Future<LocalDraft> _persist({required bool submit}) async {
    final state = AppScope.of(context);
    final now = DateTime.now();
    final draft = LocalDraft(
      id: _draftId.isEmpty ? const Uuid().v4() : _draftId,
      projectId: state.selectedProject!.projectId,
      formId: widget.form.formId,
      formName: _survey?.formName ?? widget.form.formName,
      surveyJson: _survey?.surveyJson ?? '',
      answers: _answers,
      media: _media,
      serverSubmissionId: _serverSubmissionId,
      syncState: DraftSyncState.readyToSync,
      submitWhenSynced: submit,
      createdAt: _createdAt ?? now,
      updatedAt: now,
      error: '',
    );
    await state.database.saveDraft(draft);
    _draftId = draft.id;
    _createdAt = draft.createdAt;
    await state.refreshBadges();
    return draft;
  }

  Future<void> _saveDraft() async {
    setState(() => _saving = true);
    final state = AppScope.of(context);
    try {
      var draft = await _persist(submit: false);
      if (await state.sync.hasConnection()) {
        draft = await state.sync.syncOne(draft);
        _serverSubmissionId = draft.serverSubmissionId;
        _media = draft.media;
        if (mounted) showAppMessage(context, 'Draft saved to the server.');
      } else if (mounted) {
        showAppMessage(context, 'Draft saved offline and queued for synchronisation.');
      }
      await state.refreshBadges();
    } catch (error) {
      if (mounted) showAppMessage(context, 'Draft saved locally. Sync failed: $error', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _submit() async {
    final schema = _schema;
    if (schema == null) return;
    final errors = validateSurvey(schema, _answers);
    setState(() => _errors = errors);
    if (errors.isNotEmpty) {
      final first = errors.values.first;
      showAppMessage(context, first, error: true);
      final pageWithError = schema.pages.indexWhere(
        (page) => page.fields.any((field) => errors.containsKey(field.id)),
      );
      if (pageWithError >= 0) setState(() => _pageIndex = pageWithError);
      return;
    }

    setState(() => _saving = true);
    final state = AppScope.of(context);
    try {
      final draft = await _persist(submit: true);
      if (await state.sync.hasConnection()) {
        await state.sync.syncOne(draft);
        await state.database.deleteDraft(draft.id);
        await state.refreshBadges();
        if (mounted) {
          showAppMessage(context, 'Form submitted for Quality Checker review.');
          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          showAppMessage(context, 'No internet. Submission is safely queued and will sync later.');
          Navigator.pop(context, true);
        }
      }
    } catch (error) {
      if (mounted) showAppMessage(context, 'Submission queued, but sync failed: $error', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _nextPage() {
    final schema = _schema!;
    final page = schema.pages[_pageIndex];
    final pageErrors = <String, String>{};
    for (final field in page.fields) {
      final error = validateField(field, _answers);
      if (error != null) pageErrors[field.id] = error;
    }
    if (pageErrors.isNotEmpty) {
      setState(() => _errors = {..._errors, ...pageErrors});
      showAppMessage(context, pageErrors.values.first, error: true);
      return;
    }
    setState(() => _pageIndex++);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final schema = _schema;
    if (schema == null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.form.formName)),
        body: const EmptyState(
          icon: Icons.error_outline,
          title: 'Survey unavailable',
          message: 'The published survey schema could not be loaded.',
        ),
      );
    }
    final page = schema.pages[_pageIndex];
    final visible = page.fields
        .map((field) => (field, runtimeState(field, _answers)))
        .where((item) => !item.$2.hidden)
        .toList();
    final answerable = schema.allFields.where((field) => !field.isLayout && !runtimeState(field, _answers).hidden).toList();
    final answered = answerable.where((field) => valuePresent(_answers[field.id])).length;
    final progress = answerable.isEmpty ? 0.0 : answered / answerable.length;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(schema.title),
          actions: [
            TextButton.icon(
              onPressed: _saving ? null : _saveDraft,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save'),
            ),
          ],
        ),
        body: Column(
          children: [
            LinearProgressIndicator(value: progress),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 120),
                children: [
                  Text(
                    page.title,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  if (page.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(page.description, style: TextStyle(color: Colors.blueGrey.shade600)),
                  ],
                  const SizedBox(height: 20),
                  ...visible.map(
                    (item) => DynamicSurveyField(
                      key: ValueKey(item.$1.id),
                      field: item.$1,
                      value: item.$2.value ?? _answers[item.$1.id],
                      error: _errors[item.$1.id],
                      readOnly: item.$2.readOnly,
                      onChanged: (value) => _setAnswer(item.$1.id, value),
                      onMedia: _setMedia,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE5EAF0))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pageIndex == 0 || _saving ? null : () => setState(() => _pageIndex--),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: _pageIndex < schema.pages.length - 1
                      ? FilledButton.icon(
                          onPressed: _saving ? null : _nextPage,
                          icon: const Icon(Icons.arrow_forward),
                          label: Text('Next · ${_pageIndex + 1}/${schema.pages.length}'),
                        )
                      : FilledButton.icon(
                          onPressed: _saving ? null : _submit,
                          icon: _saving
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.send_outlined),
                          label: Text(_saving ? 'Working...' : 'Submit'),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
