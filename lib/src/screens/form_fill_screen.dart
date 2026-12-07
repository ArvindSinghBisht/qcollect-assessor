import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/app_state.dart';
import 'package:qcollect_assessor/src/core/location_capture.dart';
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
  bool _saving = false;
  String _draftId = '';
  DateTime? _createdAt;
  String _serverSubmissionId = '';
  bool _initialised = false;
  bool _capturingLocation = false;
  String _locationError = '';
  SubmissionLocation? _submissionLocation;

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
        _submissionLocation = locationFromAnswers(_answers);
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
      if (_serverSubmissionId.isNotEmpty) {
        await _hydrateMediaFromServer(state);
      }
      unawaited(_refreshSubmissionLocation(force: _submissionLocation == null));
    } catch (error) {
      if (mounted) showAppMessage(context, '$error', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _hydrateMediaFromServer(AppState state) async {
    try {
      final photos = await state.submissions.getPhotos(
        submissionId: _serverSubmissionId,
        projectId: state.selectedProject!.projectId,
      );
      if (photos.isEmpty || !mounted) return;

      final nextAnswers = Map<String, dynamic>.from(_answers);
      final nextMedia = [..._media];
      final schema = _schema;
      final photoFields = schema == null
          ? const <SurveyField>[]
          : schema.allFields
              .where(
                (field) =>
                    field.type == 'Geotagged photo' ||
                    field.type == 'File upload' ||
                    field.type == 'Signature',
              )
              .toList();

      final photosById = {
        for (final photo in photos)
          if (photo.id.isNotEmpty) photo.id: photo,
      };
      final claimed = <String>{};

      for (final field in photoFields) {
        final value = nextAnswers[field.id];
        SubmissionPhoto? photo;
        if (value is Map) {
          final photoId = '${value['photoId'] ?? value['id'] ?? ''}'.trim();
          if (photoId.isNotEmpty && photosById.containsKey(photoId)) {
            photo = photosById[photoId];
          } else {
            final name = '${value['fileName'] ?? ''}'.trim();
            if (name.isNotEmpty) {
              for (final candidate in photos) {
                if (claimed.contains(candidate.id)) continue;
                if (candidate.fileName == name ||
                    candidate.fileName.endsWith(name) ||
                    name.endsWith(candidate.fileName)) {
                  photo = candidate;
                  break;
                }
              }
            }
          }
        }
        if (photo == null) continue;
        claimed.add(photo.id);

        final existing = nextAnswers[field.id];
        final map = existing is Map
            ? Map<String, dynamic>.from(existing)
            : <String, dynamic>{
                'fileName': photo.fileName,
              };
        if (photo.fileUrl.isNotEmpty) {
          map['url'] = photo.fileUrl;
          map['photoUrl'] = photo.fileUrl;
        }
        if (photo.id.isNotEmpty) map['photoId'] = photo.id;
        if ('${map['fileName'] ?? ''}'.trim().isEmpty) {
          map['fileName'] = photo.fileName;
        }
        nextAnswers[field.id] = map;

        Uint8List? previewBytes;
        try {
          final path = photo.fileUrl.trim().isEmpty
              ? '/photos/${photo.id}'
              : state.api.resolveMediaUrl(photo.fileUrl);
          final response = await state.api.dio.get<List<int>>(
            path,
            options: Options(responseType: ResponseType.bytes),
          );
          final data = response.data;
          if (data != null && data.isNotEmpty) {
            previewBytes = Uint8List.fromList(data);
          }
        } catch (_) {
          previewBytes = null;
        }

        nextMedia.removeWhere((item) => item.fieldId == field.id);
        nextMedia.add(
          LocalMedia(
            fieldId: field.id,
            path: '',
            fileName: photo.fileName,
            mimeType: 'image/jpeg',
            sizeBytes: previewBytes?.length ?? 0,
            bytes: previewBytes,
            uploaded: true,
            photoId: photo.id,
            latitude: photo.latitude,
            longitude: photo.longitude,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _answers = nextAnswers;
        _media = nextMedia;
      });
    } catch (_) {
      // Preview hydration is best-effort; answers still restore.
    }
  }

  Uint8List? _previewBytesFor(String fieldId) {
    for (final media in _media) {
      if (media.fieldId == fieldId &&
          media.bytes != null &&
          media.bytes!.isNotEmpty) {
        return media.bytes;
      }
    }
    return null;
  }

  void _applySubmissionLocation(SubmissionLocation location) {
    _submissionLocation = location;
    _locationError = '';
    _answers = {
      ..._answers,
      submissionLocationAnswerKey: location.toAnswerMap(),
    };
  }

  Future<bool> _refreshSubmissionLocation({bool force = false}) async {
    if (!force && _submissionLocation != null) return true;
    if (!mounted) return false;
    setState(() {
      _capturingLocation = true;
      _locationError = '';
    });
    try {
      final location = await captureSubmissionLocation();
      if (!mounted) return false;
      setState(() => _applySubmissionLocation(location));
      return true;
    } catch (error) {
      if (!mounted) return false;
      setState(() => _locationError = stripExceptionPrefix('$error'));
      return false;
    } finally {
      if (mounted) setState(() => _capturingLocation = false);
    }
  }

  /// Always re-read GPS before first server create so late permission grants
  /// and slow fixes are not frozen as 0,0 forever.
  Future<bool> _ensureSubmissionLocationForSync() async {
    if (_serverSubmissionId.isNotEmpty && _submissionLocation != null) {
      return true;
    }
    final ok = await _refreshSubmissionLocation(force: true);
    if (ok) return true;
    if (!mounted) return false;
    showAppMessage(
      context,
      _locationError.isEmpty
          ? 'Location is required. Allow location access and try again.'
          : _locationError,
      error: true,
    );
    return false;
  }

  void _setAnswer(String fieldId, dynamic value) {
    setState(() {
      _answers = {..._answers, fieldId: value};
      _errors.remove(fieldId);
    });
  }

  void _setMedia(LocalMedia media) {
    LocalMedia? previous;
    for (final item in _media) {
      if (item.fieldId == media.fieldId) {
        previous = item;
        break;
      }
    }
    String? previousPhotoId = previous?.photoId;
    final answer = _answers[media.fieldId];
    if ((previousPhotoId == null || previousPhotoId.isEmpty) && answer is Map) {
      final fromAnswer = '${answer['photoId'] ?? answer['id'] ?? ''}'.trim();
      if (fromAnswer.isNotEmpty) previousPhotoId = fromAnswer;
    }
    final next = (previousPhotoId != null &&
            previousPhotoId.isNotEmpty &&
            previousPhotoId != media.photoId)
        ? media.copyWith(replacesPhotoId: previousPhotoId, uploaded: false)
        : media.copyWith(uploaded: false);
    setState(() {
      _media = [
        ..._media.where((item) => item.fieldId != media.fieldId),
        next,
      ];
    });
  }

  Future<LocalDraft> _persist({required bool submit}) async {
    final state = AppScope.of(context);
    final now = DateTime.now();
    final answers = Map<String, dynamic>.from(_answers);
    if (_submissionLocation != null) {
      answers[submissionLocationAnswerKey] = _submissionLocation!.toAnswerMap();
    }
    final draft = LocalDraft(
      id: _draftId.isEmpty ? const Uuid().v4() : _draftId,
      projectId: state.selectedProject!.projectId,
      formId: widget.form.formId,
      formName: _survey?.formName ?? widget.form.formName,
      surveyJson: _survey?.surveyJson ?? '',
      answers: answers,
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
      // Capture/retry GPS before first server create (late allow + slow fix).
      if (_serverSubmissionId.isEmpty && await state.sync.hasConnection()) {
        final ready = await _ensureSubmissionLocationForSync();
        if (!ready) {
          await _persist(submit: false);
          await state.refreshBadges();
          state.bumpLists();
          return;
        }
      }
      var draft = await _persist(submit: false);
      if (await state.sync.hasConnection()) {
        draft = await state.sync.syncOne(draft);
        _serverSubmissionId = draft.serverSubmissionId;
        _media = draft.media;
        if (mounted) {
          showAppMessage(context, 'Draft saved to the server.');
          Navigator.pop(context);
        }
      } else if (mounted) {
        showAppMessage(context, 'Draft saved offline and queued for synchronisation.');
        Navigator.pop(context);
      }
      await state.refreshBadges();
      state.bumpLists();
    } catch (error) {
      if (mounted) {
        showAppMessage(context, 'Draft saved locally. Sync failed: $error', error: true);
      }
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
      final summary = errors.values.take(3).join(' · ');
      showAppMessage(context, summary, error: true);
      final pageWithError = schema.pages.indexWhere(
        (page) => page.fields.any((field) => errors.containsKey(field.id)),
      );
      if (pageWithError >= 0) setState(() => _pageIndex = pageWithError);
      return;
    }

    setState(() => _saving = true);
    final state = AppScope.of(context);
    try {
      if (_serverSubmissionId.isEmpty && await state.sync.hasConnection()) {
        final ready = await _ensureSubmissionLocationForSync();
        if (!ready) {
          await _persist(submit: true);
          await state.refreshBadges();
          state.bumpLists();
          return;
        }
      }
      final draft = await _persist(submit: true);
      if (await state.sync.hasConnection()) {
        await state.sync.syncOne(draft);
        await state.database.deleteDraft(draft.id);
        await state.refreshBadges();
        state.bumpLists();
        if (mounted) {
          _finishSubmit(
            state,
            message: 'Submitted successfully. Sent for Quality Checker review.',
            goToHistory: true,
            success: true,
          );
        }
      } else {
        await state.refreshBadges();
        state.bumpLists();
        if (mounted) {
          _finishSubmit(
            state,
            message:
                'No internet. Submission is safely queued and will sync later.',
            goToHistory: false,
            success: true,
          );
        }
      }
    } catch (error) {
      if (mounted) {
        showAppMessage(context, 'Submission queued, but sync failed: $error', error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Pop fill, optionally switch to History, then show a lasting success snackbar
  /// on the root messenger (so it is not cleared with this route).
  void _finishSubmit(
    AppState state, {
    required String message,
    required bool goToHistory,
    bool success = false,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    if (goToHistory) {
      // History tab index in HomeShell bottom nav.
      state.requestHomeTab(2);
    }
    Navigator.pop(context, true);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? const Color(0xFF0F6A46) : null,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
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

  Widget _buildLocationBanner() {
    final location = _submissionLocation;
    final String title;
    final Color tone;
    if (_capturingLocation) {
      title = 'Getting GPS location…';
      tone = Colors.blueGrey.shade700;
    } else if (location != null) {
      title =
          'Location ${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}';
      tone = const Color(0xFF0F6A46);
    } else if (_locationError.isNotEmpty) {
      title = _locationError;
      tone = const Color(0xFFB42318);
    } else {
      title = 'Location not captured yet';
      tone = Colors.blueGrey.shade700;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EAF0)),
      ),
      child: Row(
        children: [
          Icon(Icons.my_location, size: 20, color: tone),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: tone,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          TextButton(
            onPressed: _capturingLocation || _saving
                ? null
                : () => unawaited(_refreshSubmissionLocation(force: true)),
            child: Text(_capturingLocation ? '…' : 'Refresh'),
          ),
        ],
      ),
    );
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
    final answerable = schema.allFields
        .where((field) => !field.isLayout && !runtimeState(field, _answers).hidden)
        .toList();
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
                  const SizedBox(height: 16),
                  _buildLocationBanner(),
                  ...visible.map(
                    (item) => DynamicSurveyField(
                      key: ValueKey(item.$1.id),
                      field: item.$1,
                      value: item.$2.value ?? _answers[item.$1.id],
                      error: _errors[item.$1.id],
                      readOnly: item.$2.readOnly,
                      onChanged: (value) => _setAnswer(item.$1.id, value),
                      onMedia: _setMedia,
                      previewBytes: _previewBytesFor(item.$1.id),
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
                    onPressed: _pageIndex == 0 || _saving
                        ? null
                        : () => setState(() => _pageIndex--),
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
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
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
