import 'package:flutter/material.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  Future<List<AppNotification>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<List<AppNotification>> _load() {
    final state = AppScope.of(context);
    return state.notifications.getNotifications(state.selectedProject!.projectId);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    await next;
    if (mounted) await AppScope.of(context).refreshBadges();
  }

  Future<void> _markAll() async {
    final state = AppScope.of(context);
    try {
      await state.notifications.markAllRead(state.selectedProject!.projectId);
      await state.refreshBadges();
      await _refresh();
      if (mounted) showAppMessage(context, 'All notifications marked as read.');
    } catch (error) {
      if (mounted) showAppMessage(context, '$error', error: true);
    }
  }

  Future<void> _open(AppNotification notification) async {
    final state = AppScope.of(context);
    if (!notification.read) {
      try {
        await state.notifications.markRead(
          notification.id,
          state.selectedProject!.projectId,
        );
        await state.refreshBadges();
        await _refresh();
      } catch (error) {
        if (mounted) showAppMessage(context, '$error', error: true);
      }
    }
  }

  Future<void> _delete(AppNotification notification) async {
    final state = AppScope.of(context);
    try {
      await state.notifications.delete(
        notification.id,
        state.selectedProject!.projectId,
      );
      await state.refreshBadges();
      await _refresh();
      if (mounted) showAppMessage(context, 'Notification deleted.');
    } catch (error) {
      if (mounted) showAppMessage(context, '$error', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<AppNotification>>(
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
                  child: ErrorView(message: '${snapshot.error}', onRetry: _refresh),
                ),
              ],
            );
          }
          final values = snapshot.data ?? const <AppNotification>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
            children: [
              AppPageHeader(
                title: 'Notifications',
                subtitle: 'Project updates, quality-check results and account alerts.',
                action: values.any((item) => !item.read)
                    ? TextButton(onPressed: _markAll, child: const Text('Read all'))
                    : null,
              ),
              const SizedBox(height: 16),
              if (values.isEmpty)
                const SizedBox(
                  height: 420,
                  child: EmptyState(
                    icon: Icons.notifications_none,
                    title: 'No notifications',
                    message: 'New project and submission updates will appear here.',
                  ),
                )
              else
                ...values.map(
                  (notification) => Dismissible(
                    key: ValueKey(notification.id),
                    direction: DismissDirection.endToStart,
                    confirmDismiss: (_) async {
                      await _delete(notification);
                      return false;
                    },
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.only(right: 22),
                      alignment: Alignment.centerRight,
                      decoration: BoxDecoration(
                        color: Colors.red.shade600,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.delete_outline, color: Colors.white),
                    ),
                    child: Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      color: notification.read
                          ? Colors.white
                          : Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .35),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _open(notification),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Stack(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                    child: Icon(_icon(notification.type)),
                                  ),
                                  if (!notification.read)
                                    Positioned(
                                      right: 0,
                                      top: 0,
                                      child: Container(
                                        width: 9,
                                        height: 9,
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).colorScheme.primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 13),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(notification.title, style: const TextStyle(fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 5),
                                    Text(notification.message, style: TextStyle(color: Colors.blueGrey.shade700)),
                                    const SizedBox(height: 8),
                                    Text(
                                      formatDate(notification.createdAt),
                                      style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'delete') _delete(notification);
                                  if (value == 'read') _open(notification);
                                },
                                itemBuilder: (_) => [
                                  if (!notification.read)
                                    const PopupMenuItem(value: 'read', child: Text('Mark as read')),
                                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                ],
                              ),
                            ],
                          ),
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

  IconData _icon(String type) {
    return switch (type.toUpperCase()) {
      'SUBMISSION_APPROVED' || 'APPROVED' => Icons.verified_outlined,
      'SUBMISSION_REJECTED' || 'REJECTED' => Icons.cancel_outlined,
      'PROJECT' || 'ASSIGNMENT' => Icons.assignment_outlined,
      _ => Icons.notifications_outlined,
    };
  }
}
