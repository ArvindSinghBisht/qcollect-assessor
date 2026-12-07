import 'package:flutter/material.dart';
import 'package:qcollect_assessor/src/app.dart';
import 'package:qcollect_assessor/src/core/app_state.dart';
import 'package:qcollect_assessor/src/screens/drafts_screen.dart';
import 'package:qcollect_assessor/src/screens/forms_screen.dart';
import 'package:qcollect_assessor/src/screens/notifications_screen.dart';
import 'package:qcollect_assessor/src/screens/settings_screen.dart';
import 'package:qcollect_assessor/src/screens/submissions_screen.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  int _seenTabRequestEpoch = 0;

  static const _pages = [
    FormsScreen(),
    DraftsScreen(),
    SubmissionsScreen(),
    NotificationsScreen(),
    SettingsScreen(),
  ];

  Future<void> _sync() async {
    final state = AppScope.of(context);
    try {
      showAppMessage(context, 'Synchronising queued drafts...');
      await state.syncCurrentProject();
      if (mounted) showAppMessage(context, 'Synchronisation complete.');
      setState(() {});
    } catch (error) {
      if (mounted) showAppMessage(context, '$error', error: true);
    }
  }

  void _applyPendingHomeTab(AppState state) {
    if (state.homeTabRequestEpoch == _seenTabRequestEpoch) return;
    _seenTabRequestEpoch = state.homeTabRequestEpoch;
    final tab = state.requestedHomeTab;
    if (tab == null || tab == _index) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _index = tab);
      // Drafts (1) and History (2) must re-fetch from API when focused.
      if (tab == 1 || tab == 2) {
        state.bumpLists();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    _applyPendingHomeTab(state);
    final project = state.selectedProject!;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'QCollect Assessor',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            Text(
              project.projectName,
              style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sync pending drafts',
            onPressed: _sync,
            icon: Badge(
              isLabelVisible: state.pendingDrafts > 0,
              label: Text('${state.pendingDrafts}'),
              child: const Icon(Icons.sync),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) {
          setState(() => _index = value);
          // Drafts (1) and History (2) must re-fetch from API when focused.
          if (value == 1 || value == 2) {
            state.bumpLists();
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Forms',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: state.pendingDrafts > 0,
              label: Text('${state.pendingDrafts}'),
              child: const Icon(Icons.drafts_outlined),
            ),
            selectedIcon: const Icon(Icons.drafts),
            label: 'Drafts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'History',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: state.unreadNotifications > 0,
              label: Text('${state.unreadNotifications}'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: const Icon(Icons.notifications),
            label: 'Alerts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
