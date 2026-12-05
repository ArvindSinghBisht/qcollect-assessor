import 'package:flutter/material.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/config.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<UserProfile>? _profile;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _profile ??= _load();
  }

  Future<UserProfile> _load() {
    final state = AppScope.of(context);
    return state.profile.getProfile(state.selectedProject!.projectId);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _profile = next);
    await next;
  }

  Future<void> _edit(UserProfile profile) async {
    final first = TextEditingController(text: profile.firstName);
    final last = TextEditingController(text: profile.lastName);
    final phone = TextEditingController(text: profile.phone);
    final key = GlobalKey<FormState>();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit profile'),
        content: Form(
          key: key,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: first,
                  decoration: const InputDecoration(labelText: 'First name'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'First name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(controller: last, decoration: const InputDecoration(labelText: 'Last name')),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isNotEmpty && !RegExp(r'^\d{10}$').hasMatch(text)) {
                      return 'Enter a 10-digit phone number';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(dialogContext, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != true || !mounted) return;
    final state = AppScope.of(context);
    try {
      await state.profile.updateProfile(
        projectId: state.selectedProject!.projectId,
        firstName: first.text.trim(),
        lastName: last.text.trim(),
        phone: phone.text.trim(),
      );
      await _refresh();
      if (mounted) showAppMessage(context, 'Profile updated successfully.');
    } catch (error) {
      if (mounted) showAppMessage(context, '$error', error: true);
    }
  }

  Future<void> _changePassword() async {
    final old = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final key = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change password'),
        content: Form(
          key: key,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: old,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Current password'),
                  validator: (value) => value == null || value.isEmpty ? 'Current password is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: next,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password'),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'New password is required';
                    if (value.length < 8) return 'Use at least 8 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirm,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Confirm password'),
                  validator: (value) => value != next.text ? 'Passwords do not match' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(dialogContext, true);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    final state = AppScope.of(context);
    try {
      await state.profile.changePassword(
        projectId: state.selectedProject!.projectId,
        oldPassword: old.text,
        newPassword: next.text,
      );
      if (mounted) showAppMessage(context, 'Password changed successfully.');
    } catch (error) {
      if (mounted) showAppMessage(context, '$error', error: true);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Local unsynchronised drafts remain on this device, but you will need to sign in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (confirmed == true && mounted) await AppScope.of(context).logout();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<UserProfile>(
        future: _profile,
        builder: (context, snapshot) {
          final profile = snapshot.data;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
            children: [
              const AppPageHeader(
                title: 'Settings',
                subtitle: 'Manage your account, active project and application configuration.',
              ),
              const SizedBox(height: 18),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snapshot.hasError)
                ErrorView(message: '${snapshot.error}', onRetry: _refresh)
              else if (profile != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          child: Text(
                            _initials(profile),
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 19),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${profile.firstName} ${profile.lastName}'.trim(),
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 4),
                              Text(profile.email, style: TextStyle(color: Colors.blueGrey.shade600)),
                              if (profile.phone.isNotEmpty)
                                Text(profile.phone, style: TextStyle(color: Colors.blueGrey.shade600)),
                            ],
                          ),
                        ),
                        IconButton(onPressed: () => _edit(profile), icon: const Icon(Icons.edit_outlined)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.business_center_outlined),
                      title: const Text('Active project'),
                      subtitle: Text('${state.selectedProject!.projectName}\nRole: Assessor'),
                      isThreeLine: true,
                    ),
                    if (state.accessorProjects.length > 1)
                      ListTile(
                        leading: const Icon(Icons.swap_horiz),
                        title: const Text('Switch project'),
                        subtitle: const Text('Choose another project where you are an assessor.'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: state.clearSelectedProject,
                      ),
                    ListTile(
                      leading: const Icon(Icons.lock_outline),
                      title: const Text('Change password'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _changePassword,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.cloud_outlined),
                      title: const Text('Backend API'),
                      subtitle: SelectableText(AppConfig.apiBaseUrl),
                    ),
                    ListTile(
                      leading: const Icon(Icons.storage_outlined),
                      title: const Text('Offline drafts'),
                      subtitle: Text('${state.pendingDrafts} draft(s) stored or waiting to sync'),
                      trailing: IconButton(
                        tooltip: 'Synchronise now',
                        onPressed: () async {
                          try {
                            await state.syncCurrentProject();
                            if (!context.mounted) return;
                            showAppMessage(context, 'Synchronisation complete.');
                          } catch (error) {
                            if (!context.mounted) return;
                            showAppMessage(context, '$error', error: true);
                          }
                        },
                        icon: const Icon(Icons.sync),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout),
                label: const Text('Sign out'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
              ),
              const SizedBox(height: 14),
              Text(
                '${AppConfig.appName} • 1.0.0',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12),
              ),
            ],
          );
        },
      ),
    );
  }

  String _initials(UserProfile profile) {
    final a = profile.firstName.trim().isEmpty ? '' : profile.firstName.trim()[0];
    final b = profile.lastName.trim().isEmpty ? '' : profile.lastName.trim()[0];
    final value = '$a$b'.toUpperCase();
    return value.isEmpty ? 'A' : value;
  }
}
