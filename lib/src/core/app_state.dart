import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:qcollect_assessor/src/core/api_client.dart';
import 'package:qcollect_assessor/src/core/jwt_expiry.dart';
import 'package:qcollect_assessor/src/core/local_database.dart';
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:qcollect_assessor/src/core/services.dart';

class AppState extends ChangeNotifier {
  AppState({required this.database}) {
    api.onUnauthorized = () => unawaited(logout(callServer: false));
    auth = AuthService(api);
    forms = FormsService(api, database);
    submissions = SubmissionService(api);
    dashboard = DashboardService(api);
    notifications = NotificationService(api);
    profile = ProfileService(api);
    sync = SyncService(database: database, submissions: submissions);
  }

  static const _storage = FlutterSecureStorage();
  static const _sessionKey = 'qcollect_session';
  static const _projectKey = 'qcollect_selected_project';

  final LocalDatabase database;
  final ApiClient api = ApiClient();
  late final AuthService auth;
  late final FormsService forms;
  late final SubmissionService submissions;
  late final DashboardService dashboard;
  late final NotificationService notifications;
  late final ProfileService profile;
  late final SyncService sync;

  AuthSession? session;
  ProjectMembership? selectedProject;
  bool restoring = true;
  bool authenticating = false;
  String authError = '';
  int pendingDrafts = 0;
  int unreadNotifications = 0;
  /// Bumped after submit/sync/tab focus so History and Drafts reload from API.
  int listEpoch = 0;
  /// Home shell tab index requested after flows like submit → History.
  int? requestedHomeTab;
  /// Bumped with [requestHomeTab] so [HomeShell] can switch tabs.
  int homeTabRequestEpoch = 0;

  bool get isLoggedIn => session != null && session!.accessToken.isNotEmpty;
  bool get needsProjectSelection => isLoggedIn && selectedProject == null;
  List<ProjectMembership> get accessorProjects =>
      session?.accessorProjects ?? const [];

  Future<void> restoreSession() async {
    restoring = true;
    notifyListeners();
    try {
      final rawSession = await _storage.read(key: _sessionKey);
      final rawProject = await _storage.read(key: _projectKey);
      if (rawSession != null && rawSession.isNotEmpty) {
        session = AuthSession.decode(rawSession);
      }
      if (session != null && isJwtExpired(session!.accessToken)) {
        session = null;
        selectedProject = null;
        await _storage.delete(key: _sessionKey);
        await _storage.delete(key: _projectKey);
        api.clearSession();
        return;
      }
      if (rawProject != null && rawProject.isNotEmpty && session != null) {
        final id = ProjectMembership.fromJson(
          asMap(jsonDecode(rawProject)),
        ).projectId;
        selectedProject = accessorProjects.cast<ProjectMembership?>().firstWhere(
              (item) => item?.projectId == id,
              orElse: () => null,
            );
      }
      _applyApiSession();
      await refreshBadges();
    } catch (_) {
      session = null;
      selectedProject = null;
      api.clearSession();
    } finally {
      restoring = false;
      notifyListeners();
    }
  }


  Future<void> login(String email, String password) async {
    authenticating = true;
    authError = '';
    notifyListeners();
    try {
      final result = await auth.login(email, password);
      if (result.accessorProjects.isEmpty) {
        throw const ApiException(
          'This account has no ACCESSOR project membership.',
        );
      }
      session = result;
      selectedProject = result.accessorProjects.length == 1
          ? result.accessorProjects.first
          : null;
      await _storage.write(key: _sessionKey, value: result.encode());
      if (selectedProject != null) {
        await _storage.write(
          key: _projectKey,
          value: selectedProject!.encode(),
        );
      } else {
        await _storage.delete(key: _projectKey);
      }
      _applyApiSession();
      await refreshBadges();
    } catch (error) {
      authError = '$error';
      rethrow;
    } finally {
      authenticating = false;
      notifyListeners();
    }
  }

  Future<void> selectProject(ProjectMembership project) async {
    if (!project.isAccessor) {
      throw const ApiException('Only ACCESSOR projects can be opened here.');
    }
    selectedProject = project;
    await _storage.write(key: _projectKey, value: project.encode());
    _applyApiSession();
    await refreshBadges();
    notifyListeners();
  }

  Future<void> clearSelectedProject() async {
    selectedProject = null;
    await _storage.delete(key: _projectKey);
    _applyApiSession();
    notifyListeners();
  }

  Future<void> refreshBadges() async {
    final project = selectedProject;
    if (project == null) {
      pendingDrafts = 0;
      unreadNotifications = 0;
      return;
    }
    pendingDrafts = await database.pendingCount(project.projectId);
    try {
      unreadNotifications =
          await notifications.unreadCount(project.projectId);
    } catch (_) {
      unreadNotifications = 0;
    }
    notifyListeners();
  }

  void bumpLists() {
    listEpoch += 1;
    notifyListeners();
  }

  /// Ask [HomeShell] to select a bottom-nav tab (0 Forms … 4 Settings).
  void requestHomeTab(int index) {
    requestedHomeTab = index;
    homeTabRequestEpoch += 1;
    notifyListeners();
  }

  Future<void> syncCurrentProject() async {
    final project = selectedProject;
    if (project == null) return;
    await sync.syncPending(project.projectId);
    await refreshBadges();
    bumpLists();
  }

  Future<void> logout({bool callServer = true}) async {
    final projectId = selectedProject?.projectId ?? '';
    if (callServer && projectId.isNotEmpty) {
      try {
        await profile.logout(projectId);
      } catch (_) {}
    }
    session = null;
    selectedProject = null;
    pendingDrafts = 0;
    unreadNotifications = 0;
    api.clearSession();
    await _storage.delete(key: _sessionKey);
    await _storage.delete(key: _projectKey);
    notifyListeners();
  }

  void _applyApiSession() {
    api.setSession(
      token: session?.accessToken ?? '',
      projectId: selectedProject?.projectId ?? '',
    );
  }
}

extension ProjectMembershipStorage on ProjectMembership {
  String encode() => jsonEncode(toJson());
}
