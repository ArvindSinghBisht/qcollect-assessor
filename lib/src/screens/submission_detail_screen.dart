import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/answer_display.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/survey/survey_models.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';

class SubmissionDetailScreen extends StatefulWidget {
  const SubmissionDetailScreen({super.key, required this.submissionId});
  final String submissionId;

  @override
  State<SubmissionDetailScreen> createState() => _SubmissionDetailScreenState();
}

class _SubmissionDetailScreenState extends State<SubmissionDetailScreen> {
  Future<_DetailBundle>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<_DetailBundle> _load() async {
    final state = AppScope.of(context);
    final projectId = state.selectedProject!.projectId;
    final results = await Future.wait<dynamic>([
      state.submissions.getSubmission(
        submissionId: widget.submissionId,
        projectId: projectId,
      ),
      state.submissions.getSurvey(
        submissionId: widget.submissionId,
        projectId: projectId,
      ),
      state.submissions.getPhotos(
        submissionId: widget.submissionId,
        projectId: projectId,
      ),
    ]);
    return _DetailBundle(
      submission: results[0] as SubmissionSummary,
      survey: results[1] as SubmissionSurveyData,
      photos: results[2] as List<SubmissionPhoto>,
    );
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submission details')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<_DetailBundle>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * .7,
                    child: ErrorView(message: '${snapshot.error}', onRetry: _refresh),
                  ),
                ],
              );
            }
            final bundle = snapshot.data!;
            final schema = SurveySchema.fromJsonString(bundle.survey.surveyJson);
            final answers = _parseAnswers(bundle.survey.answersJson);
            final photos = _photosForAnswers(bundle.photos, answers);
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                schema.title,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w900,
                                    ),
                              ),
                            ),
                            StatusPill(status: bundle.submission.status),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _MetaRow(
                          icon: Icons.schedule,
                          label: bundle.submission.submittedAt == null
                              ? 'Not submitted yet'
                              : formatDate(bundle.submission.submittedAt),
                        ),
                        if (bundle.submission.latitude != null &&
                            bundle.submission.longitude != null)
                          _MetaRow(
                            icon: Icons.location_on_outlined,
                            label:
                                '${bundle.submission.latitude!.toStringAsFixed(6)}, ${bundle.submission.longitude!.toStringAsFixed(6)}',
                          ),
                        _MetaRow(
                          icon: Icons.tag,
                          label: 'ID ${bundle.submission.id}',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Responses',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                ...schema.pages.expand(
                  (page) => [
                    if (schema.pages.length > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 8),
                        child: Text(
                          page.title,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ...page.fields.where((field) => !field.isLayout).map(
                          (field) => _AnswerCard(
                            label: field.label,
                            value: displayAnswerValue(answers[field.id]),
                          ),
                        ),
                  ],
                ),
                if (photos.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    'Uploaded evidence',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  ...photos.map(
                    (photo) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AspectRatio(
                            aspectRatio: 16 / 9,
                            child: _AuthenticatedImage(url: photo.fileUrl, photoId: photo.id),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  photo.fileName.isEmpty ? 'Evidence photo' : photo.fileName,
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                                if (photo.latitude != null && photo.longitude != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '${photo.latitude!.toStringAsFixed(6)}, ${photo.longitude!.toStringAsFixed(6)}',
                                    style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Map<String, dynamic> _parseAnswers(String value) {
    try {
      final decoded = asMap(jsonDecode(value));
      return asMap(decoded['answers']).isNotEmpty ? asMap(decoded['answers']) : decoded;
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  /// Prefer photos referenced by answers (photoId / fileName) so retake orphans
  /// do not clutter History when DELETE soft-delete lags.
  List<SubmissionPhoto> _photosForAnswers(
    List<SubmissionPhoto> photos,
    Map<String, dynamic> answers,
  ) {
    final ids = <String>{};
    final names = <String>{};
    for (final value in answers.values) {
      if (value is! Map) continue;
      final id = '${value['photoId'] ?? value['id'] ?? ''}'.trim();
      if (id.isNotEmpty) ids.add(id);
      final name = '${value['fileName'] ?? ''}'.trim();
      if (name.isNotEmpty) names.add(name);
    }
    if (ids.isEmpty && names.isEmpty) return photos;
    final filtered = photos.where((photo) {
      if (ids.contains(photo.id)) return true;
      if (names.contains(photo.fileName)) return true;
      return names.any(
        (name) =>
            photo.fileName.endsWith(name) || name.endsWith(photo.fileName),
      );
    }).toList();
    return filtered.isEmpty ? photos : filtered;
  }

}

class _DetailBundle {
  const _DetailBundle({required this.submission, required this.survey, required this.photos});
  final SubmissionSummary submission;
  final SubmissionSurveyData survey;
  final List<SubmissionPhoto> photos;
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.blueGrey.shade500),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: TextStyle(color: Colors.blueGrey.shade700))),
        ],
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12)),
            const SizedBox(height: 6),
            SelectableText(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _AuthenticatedImage extends StatefulWidget {
  const _AuthenticatedImage({required this.url, required this.photoId});
  final String url;
  final String photoId;

  @override
  State<_AuthenticatedImage> createState() => _AuthenticatedImageState();
}

class _AuthenticatedImageState extends State<_AuthenticatedImage> {
  Future<Uint8List>? _bytes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bytes ??= _load();
  }

  Future<Uint8List> _load() async {
    final api = AppScope.of(context).api;
    final supplied = widget.url.trim();
    final path = supplied.isEmpty ? '/photos/${widget.photoId}' : api.resolveMediaUrl(supplied);
    final response = await api.dio.get<List<int>>(
      path,
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const <int>[]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          return Image.memory(snapshot.data!, fit: BoxFit.cover);
        }
        if (snapshot.hasError) {
          return Container(
            color: Colors.blueGrey.shade50,
            alignment: Alignment.center,
            child: const Icon(Icons.broken_image_outlined, size: 44),
          );
        }
        return Container(
          color: Colors.blueGrey.shade50,
          alignment: Alignment.center,
          child: const CircularProgressIndicator(),
        );
      },
    );
  }
}
