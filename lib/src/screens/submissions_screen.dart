import 'package:flutter/material.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/screens/submission_detail_screen.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';

class SubmissionsScreen extends StatefulWidget {
  const SubmissionsScreen({super.key});

  @override
  State<SubmissionsScreen> createState() => _SubmissionsScreenState();
}

class _SubmissionsScreenState extends State<SubmissionsScreen> {
  Future<List<SubmissionSummary>>? _future;
  String _filter = 'ALL';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<List<SubmissionSummary>> _load() async {
    final state = AppScope.of(context);
    final projectId = state.selectedProject!.projectId;
    final forms = await state.forms.getAssignedForms(projectId);
    final formIds = forms.map((form) => form.formId).toSet();
    final submissions = await state.submissions.getMySubmissions(projectId);
    return submissions.where((item) => formIds.contains(item.formId)).toList();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    await next;
  }

  Future<void> _open(SubmissionSummary submission) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SubmissionDetailScreen(submissionId: submission.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<SubmissionSummary>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ListView(
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * .65,
                  child: ErrorView(
                    message: '${snapshot.error}',
                    onRetry: _refresh,
                  ),
                ),
              ],
            );
          }
          final all = snapshot.data ?? const <SubmissionSummary>[];
          final values = _filter == 'ALL'
              ? all
              : all.where((item) => item.status.toUpperCase() == _filter).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
            children: [
              const AppPageHeader(
                title: 'Submission history',
                subtitle: 'Track forms sent for quality checking and their current status.',
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['ALL', 'DRAFT', 'SUBMITTED', 'APPROVED', 'REJECTED']
                      .map(
                        (status) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(status.replaceAll('_', ' ')),
                            selected: _filter == status,
                            onSelected: (_) => setState(() => _filter = status),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),
              if (values.isEmpty)
                const SizedBox(
                  height: 420,
                  child: EmptyState(
                    icon: Icons.fact_check_outlined,
                    title: 'No submissions found',
                    message: 'Completed assessments will appear here after they are saved or submitted.',
                  ),
                )
              else
                ...values.map(
                  (submission) => Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _open(submission),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                              child: Icon(
                                Icons.assignment_turned_in_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Form ${_shortId(submission.formId)}',
                                    style: const TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    submission.submittedAt == null
                                        ? 'Saved as server draft'
                                        : formatDate(submission.submittedAt),
                                    style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12),
                                  ),
                                  if (submission.latitude != null && submission.longitude != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      '${submission.latitude!.toStringAsFixed(5)}, ${submission.longitude!.toStringAsFixed(5)}',
                                      style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 11),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            StatusPill(status: submission.status),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String _shortId(String value) {
    if (value.length <= 8) return value;
    return value.substring(0, 8).toUpperCase();
  }
}
