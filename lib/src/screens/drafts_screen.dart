import 'package:flutter/material.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/screens/form_fill_screen.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';

class DraftsScreen extends StatefulWidget {
  const DraftsScreen({super.key});

  @override
  State<DraftsScreen> createState() => _DraftsScreenState();
}

class _DraftsScreenState extends State<DraftsScreen> {
  Future<List<LocalDraft>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<List<LocalDraft>> _load() async {
    final state = AppScope.of(context);
    final drafts = await state.database.listDrafts(
      state.selectedProject!.projectId,
      includeSynced: true,
    );
    return drafts
        .where(
          (draft) =>
              !(draft.submitWhenSynced &&
                  draft.syncState == DraftSyncState.synced),
        )
        .toList();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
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
    if (mounted) await _refresh();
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
                'Drafts are stored on the device first. They can be resumed safely and synchronised when connectivity is available.',
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<LocalDraft>>(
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
              final drafts = snapshot.data ?? const [];
              if (drafts.isEmpty) {
                return const EmptyState(
                  icon: Icons.drafts_outlined,
                  title: 'No local drafts',
                  message:
                      'Save a form as draft or queue a submission while offline.',
                );
              }
              return Column(
                children: drafts
                    .map(
                      (draft) => Padding(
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
                                        draft.formName,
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
                                        onPressed: draft.syncState ==
                                                DraftSyncState.syncing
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
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
