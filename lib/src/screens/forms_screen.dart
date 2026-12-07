import 'package:flutter/material.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/screens/form_fill_screen.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';

class FormsScreen extends StatefulWidget {
  const FormsScreen({super.key});

  @override
  State<FormsScreen> createState() => _FormsScreenState();
}

class _FormsScreenState extends State<FormsScreen> {
  Future<List<AssignedForm>>? _forms;
  Future<AccessorDashboard>? _dashboard;
  String _query = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _forms ??= _loadForms();
    _dashboard ??= _loadDashboard();
  }

  Future<List<AssignedForm>> _loadForms() {
    final state = AppScope.of(context);
    return state.forms.getAssignedForms(state.selectedProject!.projectId);
  }

  Future<AccessorDashboard> _loadDashboard() async {
    final state = AppScope.of(context);
    final projectId = state.selectedProject!.projectId;
    final forms = await state.forms.getAssignedForms(projectId);
    final formIds = forms.map((form) => form.formId).toSet();
    final submissions = await state.submissions.getMySubmissions(projectId);
    final scoped = submissions.where((item) => formIds.contains(item.formId)).toList();
    int count(String status) => scoped
        .where((item) => item.status.toUpperCase() == status)
        .length;
    return AccessorDashboard(
      totalSubmissions: scoped.length,
      draft: count('DRAFT'),
      submitted: count('SUBMITTED'),
      approved: count('APPROVED'),
      rejected: count('REJECTED'),
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _forms = _loadForms();
      _dashboard = _loadDashboard();
    });
    await Future.wait([_forms!, _dashboard!.catchError((_) => const AccessorDashboard(totalSubmissions: 0, draft: 0, submitted: 0, approved: 0, rejected: 0))]);
  }

  Future<void> _openForm(AssignedForm form) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => FormFillScreen(form: form)),
    );
    if (mounted) {
      await AppScope.of(context).refreshBadges();
      setState(() => _dashboard = _loadDashboard());
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        children: [
          const AppPageHeader(
            title: 'My assigned forms',
            subtitle: 'Open a published form, capture field evidence, save a draft, or submit it for quality review.',
          ),
          const SizedBox(height: 16),
          FutureBuilder<AccessorDashboard>(
            future: _dashboard,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox(height: 4);
              final dashboard = snapshot.data!;
              return LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  // Fit two compact metric tiles per row on ~390px phones.
                  final tileWidth = width >= 520
                      ? (width - 20) / 3
                      : (width - 10) / 2;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _Metric(
                        width: tileWidth,
                        label: 'Total',
                        value: dashboard.totalSubmissions,
                        icon: Icons.assignment_turned_in_outlined,
                      ),
                      _Metric(
                        width: tileWidth,
                        label: 'Drafts',
                        value: dashboard.draft,
                        icon: Icons.drafts_outlined,
                      ),
                      _Metric(
                        width: tileWidth,
                        label: 'Submitted',
                        value: dashboard.submitted,
                        icon: Icons.outbox_outlined,
                      ),
                      _Metric(
                        width: tileWidth,
                        label: 'Approved',
                        value: dashboard.approved,
                        icon: Icons.verified_outlined,
                      ),
                      _Metric(
                        width: tileWidth,
                        label: 'Rejected',
                        value: dashboard.rejected,
                        icon: Icons.cancel_outlined,
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search forms',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<AssignedForm>>(
            future: _forms,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return ErrorView(message: '${snapshot.error}', onRetry: _refresh);
              }
              final forms = (snapshot.data ?? const <AssignedForm>[])
                  .where(
                    (form) =>
                        _query.isEmpty ||
                        form.formName.toLowerCase().contains(_query),
                  )
                  .toList();
              if ((snapshot.data ?? const []).isEmpty) {
                return const EmptyState(
                  icon: Icons.assignment_late_outlined,
                  title: 'No assigned forms',
                  message: 'Published forms assigned to this project will appear here.',
                );
              }
              if (forms.isEmpty) {
                return const EmptyState(
                  icon: Icons.search_off_outlined,
                  title: 'No matching forms',
                  message: 'Try a different search term.',
                );
              }
              return Column(
                children: forms
                    .map(
                      (form) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _openForm(form),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 25,
                                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                    child: Icon(Icons.description_outlined, color: Theme.of(context).colorScheme.primary),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(form.formName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                                        const SizedBox(height: 5),
                                        Text('Version ${form.version}', style: TextStyle(color: Colors.blueGrey.shade600)),
                                      ],
                                    ),
                                  ),
                                  FilledButton.tonal(
                                    onPressed: () => _openForm(form),
                                    child: const Text('Start'),
                                  ),
                                ],
                              ),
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

class _Metric extends StatelessWidget {
  const _Metric({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
  });

  final double width;
  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE5EAF0)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$value',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
