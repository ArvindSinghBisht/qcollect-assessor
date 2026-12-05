import 'package:flutter/material.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';

class ProjectSelectionScreen extends StatelessWidget {
  const ProjectSelectionScreen({super.key});

  Future<void> _open(BuildContext context, ProjectMembership project) async {
    try {
      await AppScope.of(context).selectProject(project);
    } catch (error) {
      if (context.mounted) showAppMessage(context, '$error', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final projects = state.accessorProjects;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select project'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => state.logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppPageHeader(
              title: 'Choose your field project',
              subtitle:
                  'Your account can have different roles in different projects. Only ACCESSOR memberships are shown here.',
            ),
            const SizedBox(height: 20),
            if (projects.isEmpty)
              const EmptyState(
                icon: Icons.folder_off_outlined,
                title: 'No assessor projects',
                message:
                    'Ask a Tenant Admin or Project Admin to add this account as ACCESSOR in a project.',
              )
            else
              ...projects.map(
                (project) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _open(context, project),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                              child: Icon(
                                Icons.assignment_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    project.projectName,
                                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    project.projectId,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade500),
                                  ),
                                  const SizedBox(height: 8),
                                  const StatusPill(status: 'ACCESSOR'),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
