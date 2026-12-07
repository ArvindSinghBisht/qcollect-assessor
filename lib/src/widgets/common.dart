import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.blueGrey.shade600,
                    ),
              ),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                icon,
                size: 32,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.blueGrey.shade600),
            ),
            if (action != null) ...[
              const SizedBox(height: 18),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.error_outline,
      title: 'Could not load this page',
      message: message,
      action: FilledButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Retry'),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final value = status.toUpperCase();
    final color = switch (value) {
      'APPROVED' || 'SYNCED' => Colors.green,
      'REJECTED' || 'SYNCFAILED' || 'SYNC_FAILED' => Colors.red,
      'SUBMITTED' || 'UNDER_REVIEW' || 'READYTOSYNC' || 'READY_TO_SYNC' => Colors.orange,
      'SYNCING' => Colors.blue,
      _ => Colors.blueGrey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        value.replaceAll('_', ' '),
        style: TextStyle(color: color.shade700, fontWeight: FontWeight.w800, fontSize: 11),
      ),
    );
  }
}

String formatDate(DateTime? value) {
  if (value == null) return 'Not available';
  return DateFormat('dd MMM yyyy, hh:mm a').format(value.toLocal());
}

void showAppMessage(
  BuildContext context,
  String message, {
  bool error = false,
  bool success = false,
  Duration? duration,
}) {
  final cleaned = stripExceptionPrefix(message);
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(cleaned),
      backgroundColor: error
          ? Colors.red.shade700
          : success
              ? const Color(0xFF0F6A46)
              : null,
      behavior: SnackBarBehavior.floating,
      duration: duration ??
          Duration(seconds: success || error ? 4 : 3),
    ),
  );
}

/// Strip Dart's default `Exception: ` / `Error: ` prefix from stringified errors.
String stripExceptionPrefix(String message) {
  final trimmed = message.trim();
  return trimmed.replaceFirst(RegExp(r'^(Exception|Error):\s*'), '');
}
