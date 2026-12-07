import 'package:flutter/material.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/draft_label.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/screens/form_fill_screen.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';

class DraftsScreen extends StatefulWidget {
  const DraftsScreen({super.key});

  @override
  State<DraftsScreen> createState() => _DraftsScreenState();
}

class _DraftsScreenState extends State<DraftsScreen>
    with WidgetsBindingObserver {
  Future<_DraftsBundle>? _future;
  int _seenEpoch = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AppScope.of(context).bumpLists();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final epoch = AppScope.of(context).listEpoch;
    if (_future == null || epoch != _seenEpoch) {
      _seenEpoch = epoch;
      _future = _load();
    }
  }

  Future<_DraftsBundle> _load() async {
    final state = AppScope.of(context);
    final projectId = state.selectedProject!.projectId;
    final forms = await state.forms.getAssignedForms(projectId);
    final formNames = {
      for (final form in forms) form.formId: form.formName,
    };

    final local = (await state.database.listDrafts(
      projectId,
      includeSynced: true,
    ))
        .where(
          (draft) =>
              !(draft.submitWhenSynced &&
                  draft.syncState == DraftSyncState.synced),
        )
        .toList();

    final siteNames = <String, String>{};
    for (final draft in local) {
      final site = siteNameFromAnswers(draft.answers);
      if (site != null) siteNames[draft.id] = site;
    }

    List<SubmissionSummary> server = const [];
    try {
      final mine = await state.submissions.getMySubmissions(projectId);
      server = mine
          .where((item) => item.status.toUpperCase() == 'DRAFT')
          .toList();
    } catch (_) {
      server = const [];
    }

    // Id-only pass first so we avoid survey fetches for drafts already local.
    server = dedupeServerDrafts(
      local: local,
      server: server,
      localSiteNames: siteNames,
    );

    if (server.isNotEmpty) {
      final lookups = await Future.wait(
        server.map((submission) async {
          try {
            final survey = await state.submissions.getSurvey(
              submissionId: submission.id,
              projectId: projectId,
            );
            final site = siteNameFromAnswers(
              parseDraftAnswers(survey.answersJson),
            );
            return MapEntry(submission.id, site);
          } catch (_) {
            return MapEntry(submission.id, null);
          }
        }),
      );
      final serverSiteNames = <String, String>{};
      for (final entry in lookups) {
        final site = entry.value;
        if (site != null && site.isNotEmpty) {
          serverSiteNames[entry.key] = site;
          siteNames[entry.key] = site;
        }
      }
      // Soft dedupe by formId + siteName once labels are known.
      server = dedupeServerDrafts(
        local: local,
        server: server,
        localSiteNames: siteNames,
        serverSiteNames: serverSiteNames,
      );
    }

    return _DraftsBundle(
      local: local,
      server: server,
      formNames: formNames,
      siteNames: siteNames,
    );
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _seenEpoch = AppScope.of(context).listEpoch;
      _future = next;
    });
    await next;
  }

  Future<void> _resume(LocalDraft draft) async {
    final form = AssignedForm(
      formId: draft.formId,
      formName: draft.formName,
      projectId: draft.projectId,
      projectName: AppScope.of(context).selectedProject!.projectName,
      version: 1,
    );
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FormFillScreen(form: form, draft: draft),
      ),
    );
    if (mounted) {
      AppScope.of(context).bumpLists();
      await _refresh();
    }
  }

  Future<void> _resumeServer(
    SubmissionSummary submission,
    String formName,
  ) async {
    final state = AppScope.of(context);
    final projectId = state.selectedProject!.projectId;
    try {
      showAppMessage(context, 'Opening server draft...');
      final survey = await state.submissions.getSurvey(
        submissionId: submission.id,
        projectId: projectId,
      );
      final answers = parseDraftAnswers(survey.answersJson);
      final draft = LocalDraft(
        id: submission.id,
        projectId: projectId,
        formId: submission.formId,
        formName: formName,
        surveyJson: survey.surveyJson,
        answers: answers,
        media: const [],
        serverSubmissionId: submission.id,
        syncState: DraftSyncState.synced,
        submitWhenSynced: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        error: '',
      );
      final form = AssignedForm(
        formId: submission.formId,
        formName: formName,
        projectId: projectId,
        projectName: state.selectedProject!.projectName,
        version: 1,
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FormFillScreen(form: form, draft: draft),
        ),
      );
      if (mounted) {
        state.bumpLists();
        await _refresh();
      }
    } catch (error) {
      if (mounted) showAppMessage(context, '$error', error: true);
    }
  }

  Future<void> _sync(LocalDraft draft) async {
    final state = AppScope.of(context);
    try {
      await state.sync.syncOne(
        draft.copyWith(
          syncState: DraftSyncState.readyToSync,
          error: '',
          updatedAt: DateTime.now(),
        ),
      );
      if (draft.submitWhenSynced) {
        await state.database.deleteDraft(draft.id);
      }
      await state.refreshBadges();
      state.bumpLists();
      if (mounted) showAppMessage(context, 'Draft synchronised.');
      await _refresh();
    } catch (error) {
      if (mounted) showAppMessage(context, '$error', error: true);
      await _refresh();
    }
  }

  Future<void> _delete(LocalDraft draft) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete draft?'),
        content: Text(
          'This removes the local copy of “${draft.formName}”. '
          'A server draft, if already created, is not deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final state = AppScope.of(context);
    await state.database.deleteDraft(draft.id);
    await state.refreshBadges();
    state.bumpLists();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        children: [
          const AppPageHeader(
            title: 'Drafts and sync queue',
            subtitle:
                'Local device drafts and server-saved drafts for this project.',
          ),
          const SizedBox(height: 16),
          FutureBuilder<_DraftsBundle>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return ErrorView(
                  message: '${snapshot.error}',
                  onRetry: _refresh,
                );
              }
              final bundle = snapshot.data ??
                  const _DraftsBundle(
                    local: [],
                    server: [],
                    formNames: {},
                    siteNames: {},
                  );
              if (bundle.local.isEmpty && bundle.server.isEmpty) {
                return const EmptyState(
                  icon: Icons.drafts_outlined,
                  title: 'No drafts',
                  message:
                      'Save a form as draft locally or on the server and it will appear here.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (bundle.local.isNotEmpty) ...[
                    Text(
                      'On this device',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Colors.blueGrey.shade700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...bundle.local.map(
                      (draft) => _localCard(
                        draft,
                        bundle.siteNames[draft.id],
                      ),
                    ),
                  ],
                  if (bundle.server.isNotEmpty) ...[
                    if (bundle.local.isNotEmpty) const SizedBox(height: 18),
                    Text(
                      'Saved on server',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Colors.blueGrey.shade700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...bundle.server.map((submission) {
                      final formName = submission.formName.isNotEmpty
                          ? submission.formName
                          : (bundle.formNames[submission.formId] ??
                              'Untitled form');
                      return _serverCard(
                        submission,
                        formName,
                        bundle.siteNames[submission.id],
                      );
                    }),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _localCard(LocalDraft draft, String? siteName) {
    final title = draftCardTitle(
      formName: draft.formName,
      siteName: siteName,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  StatusPill(status: draft.syncState.name),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Updated ${formatDate(draft.updatedAt)}',
                style: TextStyle(
                  color: Colors.blueGrey.shade600,
                  fontSize: 12,
                ),
              ),
              if (draft.submitWhenSynced) ...[
                const SizedBox(height: 6),
                Text(
                  'Queued for final submission',
                  style: TextStyle(
                    color: Colors.orange.shade800,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (draft.error.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  draft.error,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.red.shade700,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _resume(draft),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Resume'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed:
                          draft.syncState == DraftSyncState.syncing
                              ? null
                              : () => _sync(draft),
                      icon: const Icon(Icons.sync),
                      label: const Text('Sync'),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete local draft',
                    onPressed: () => _delete(draft),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _serverCard(
    SubmissionSummary submission,
    String formName,
    String? siteName,
  ) {
    final title = draftCardTitle(formName: formName, siteName: siteName);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const StatusPill(status: 'SERVER'),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                draftCardSubtitle(
                  submissionId: submission.id,
                  siteName: siteName,
                  includeSiteInSubtitle: false,
                ),
                style: TextStyle(
                  color: Colors.blueGrey.shade600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => _resumeServer(submission, formName),
                  icon: const Icon(Icons.cloud_download_outlined),
                  label: const Text('Continue'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DraftsBundle {
  const _DraftsBundle({
    required this.local,
    required this.server,
    required this.formNames,
    required this.siteNames,
  });

  final List<LocalDraft> local;
  final List<SubmissionSummary> server;
  final Map<String, String> formNames;
  final Map<String, String> siteNames;
}
