import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:qcollect_assessor/src/core/api_client.dart';
import 'package:qcollect_assessor/src/core/local_database.dart';
import 'package:qcollect_assessor/src/core/location_capture.dart';
import 'package:qcollect_assessor/src/core/models.dart';

class AuthService {
  AuthService(this.api);
  final ApiClient api;

  Future<AuthSession> login(String email, String password) async {
    final data = asMap(
      await api.post(
        '/auth/login',
        data: {'email': email.trim(), 'password': password},
      ),
    );
    final session = AuthSession.fromJson(data);
    if (session.accessToken.isEmpty) {
      throw const ApiException('Login response did not contain an access token.');
    }
    return session;
  }
}

class FormsService {
  FormsService(this.api, this.database);
  final ApiClient api;
  final LocalDatabase database;

  Future<List<AssignedForm>> getAssignedForms(String projectId) async {
    try {
      final data = asList(
        await api.get(
          '/mobile/forms',
          options: api.projectOptions(projectId),
        ),
      );
      final forms = data
          .map((item) => AssignedForm.fromJson(asMap(item)))
          .where((form) =>
              form.formId.isNotEmpty &&
              (form.projectId.isEmpty || form.projectId == projectId))
          .toList();
      return forms;
    } catch (_) {
      final cached = await database.listCachedForms(projectId);
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  Future<PublishedSurvey> getSurvey({
    required String formId,
    required String projectId,
  }) async {
    try {
      final data = asMap(
        await api.get(
          '/mobile/forms/$formId',
          options: api.projectOptions(projectId),
        ),
      );
      final survey = PublishedSurvey.fromJson(data);
      await database.cacheSurvey(survey);
      return survey;
    } catch (_) {
      final cached = await database.getCachedSurvey(formId);
      if (cached != null) return cached;
      rethrow;
    }
  }
}

class SubmissionService {
  SubmissionService(this.api);
  final ApiClient api;

  Future<SubmissionSummary> createSubmission({
    required String formId,
    required String projectId,
    required double latitude,
    required double longitude,
  }) async {
    final data = asMap(
      await api.post(
        '/submissions/forms/$formId',
        data: {'latitude': latitude, 'longitude': longitude},
        options: api.projectOptions(projectId),
      ),
    );
    return SubmissionSummary.fromJson(data);
  }

  Future<void> saveAnswers({
    required String submissionId,
    required String projectId,
    required String answersJson,
  }) async {
    await api.post(
      '/submissions/$submissionId/answers',
      data: {'answersJson': answersJson},
      options: api.projectOptions(projectId),
    );
  }

  Future<SubmissionPhoto> uploadMedia({
    required String submissionId,
    required String projectId,
    required LocalMedia media,
  }) async {
    final mime = media.mimeType.toLowerCase();
    if (mime.isNotEmpty && !mime.startsWith('image/')) {
      // Backend /photos → Cloudinary accepts images only.
      throw const ApiException('Only image files can be uploaded as evidence.');
    }
    List<int> bytes;
    if (media.bytes != null && media.bytes!.isNotEmpty) {
      bytes = media.bytes!;
    } else if (media.path.isNotEmpty) {
      final file = File(media.path);
      if (!await file.exists()) {
        throw ApiException('Local file is missing: ${media.fileName}');
      }
      bytes = await file.readAsBytes();
    } else {
      throw ApiException('Local file is missing: ${media.fileName}');
    }
    final raw = await api.uploadFile(
      path: '/submissions/$submissionId/photos',
      bytes: bytes,
      fileName: media.fileName,
      latitude: media.latitude ?? 0,
      longitude: media.longitude ?? 0,
      projectId: projectId,
    );
    return SubmissionPhoto.fromJson(asMap(raw));
  }

  Future<void> deletePhoto({
    required String photoId,
    required String projectId,
  }) async {
    final id = photoId.trim();
    if (id.isEmpty) return;
    try {
      // Prefer /submissions/photos/{id} (CustomUserDetails). Fallback /photos/{id}.
      await api.delete(
        '/submissions/photos/$id',
        options: api.projectOptions(projectId),
      );
    } catch (_) {
      try {
        await api.delete(
          '/photos/$id',
          options: api.projectOptions(projectId),
        );
      } catch (_) {
        // Best-effort: hydrate/history still prefer answer photoIds.
      }
    }
  }

  Future<SubmissionSummary> submit({
    required String submissionId,
    required String projectId,
  }) async {
    final data = asMap(
      await api.post(
        '/submissions/$submissionId/submit',
        options: api.projectOptions(projectId),
      ),
    );
    return SubmissionSummary.fromJson(data);
  }

  Future<List<SubmissionSummary>> getMySubmissions(String projectId) async {
    final data = asList(
      await api.get(
        '/submissions/my',
        options: api.projectOptions(projectId),
      ),
    );
    return data
        .map((item) => SubmissionSummary.fromJson(asMap(item)))
        .where((item) => item.id.isNotEmpty)
        .toList();
  }

  Future<SubmissionSummary> getSubmission({
    required String submissionId,
    required String projectId,
  }) async {
    final data = asMap(
      await api.get(
        '/submissions/$submissionId',
        options: api.projectOptions(projectId),
      ),
    );
    return SubmissionSummary.fromJson(data);
  }

  Future<SubmissionSurveyData> getSurvey({
    required String submissionId,
    required String projectId,
  }) async {
    final data = asMap(
      await api.get(
        '/submissions/$submissionId/survey',
        options: api.projectOptions(projectId),
      ),
    );
    return SubmissionSurveyData.fromJson(data);
  }

  Future<List<SubmissionPhoto>> getPhotos({
    required String submissionId,
    required String projectId,
  }) async {
    final data = asList(
      await api.get(
        '/submissions/$submissionId/photos',
        options: api.projectOptions(projectId),
      ),
    );
    return data
        .map((item) => SubmissionPhoto.fromJson(asMap(item)))
        .toList();
  }
}

class DashboardService {
  DashboardService(this.api);
  final ApiClient api;

  Future<AccessorDashboard> getAccessorDashboard(String projectId) async {
    final data = asMap(
      await api.get(
        '/dashboard/accessor',
        options: api.projectOptions(projectId),
      ),
    );
    return AccessorDashboard.fromJson(data);
  }
}

class NotificationService {
  NotificationService(this.api);
  final ApiClient api;

  Future<List<AppNotification>> getNotifications(String projectId) async {
    final data = asList(
      await api.get(
        '/notifications',
        options: api.projectOptions(projectId),
      ),
    );
    return data
        .map((item) => AppNotification.fromJson(asMap(item)))
        .toList();
  }

  Future<int> unreadCount(String projectId) async {
    final data = await api.get(
      '/notifications/unread-count',
      options: api.projectOptions(projectId),
    );
    if (data is num) return data.toInt();
    final map = asMap(data);
    return int.tryParse('${map['count'] ?? map['unreadCount'] ?? 0}') ?? 0;
  }

  Future<void> markRead(String id, String projectId) async {
    await api.put(
      '/notifications/$id/read',
      options: api.projectOptions(projectId),
    );
  }

  Future<void> markAllRead(String projectId) async {
    await api.put(
      '/notifications/read-all',
      options: api.projectOptions(projectId),
    );
  }

  Future<void> delete(String id, String projectId) async {
    await api.delete(
      '/notifications/$id',
      options: api.projectOptions(projectId),
    );
  }
}

class ProfileService {
  ProfileService(this.api);
  final ApiClient api;

  Future<UserProfile> getProfile(String projectId) async {
    final data = asMap(
      await api.get('/profile', options: api.projectOptions(projectId)),
    );
    return UserProfile.fromJson(data);
  }

  Future<UserProfile> updateProfile({
    required String projectId,
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    final data = asMap(
      await api.put(
        '/profile',
        data: {
          'firstName': firstName,
          'lastName': lastName,
          'phone': phone,
        },
        options: api.projectOptions(projectId),
      ),
    );
    return UserProfile.fromJson(data);
  }

  Future<void> changePassword({
    required String projectId,
    required String oldPassword,
    required String newPassword,
  }) async {
    await api.post(
      '/profile/change-password',
      data: {
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      },
      options: api.projectOptions(projectId),
    );
  }

  Future<void> logout(String projectId) async {
    await api.post('/profile/logout', options: api.projectOptions(projectId));
  }
}

class SyncService {
  SyncService({
    required this.database,
    required this.submissions,
  });

  final LocalDatabase database;
  final SubmissionService submissions;

  Future<bool> hasConnection() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<void> syncPending(String projectId) async {
    if (!await hasConnection()) return;
    final drafts = await database.listPendingSync(projectId);
    for (final draft in drafts) {
      final synced = await syncOne(draft);
      if (synced.submitWhenSynced && synced.syncState == DraftSyncState.synced) {
        await database.deleteDraft(synced.id);
      }
    }
  }

  Future<LocalDraft> syncOne(LocalDraft original) async {
    var draft = original.copyWith(
      syncState: DraftSyncState.syncing,
      error: '',
      updatedAt: DateTime.now(),
    );
    await database.saveDraft(draft);

    try {
      var submissionId = draft.serverSubmissionId;
      if (submissionId.isEmpty) {
        final location = _bestLocation(draft);
        if (location == null) {
          throw const LocationCaptureException(
            'Location is required before syncing. Allow location access and save again.',
          );
        }
        final submission = await submissions.createSubmission(
          formId: draft.formId,
          projectId: draft.projectId,
          latitude: location.$1,
          longitude: location.$2,
        );
        submissionId = submission.id;
        draft = draft.copyWith(
          serverSubmissionId: submissionId,
          updatedAt: DateTime.now(),
        );
        await database.saveDraft(draft);
      }

      final payload = {
        'answers': _sanitise(draft.answers),
        'schemaVersion': _schemaVersion(draft.surveyJson),
        'savedAt': DateTime.now().toIso8601String(),
        if (draft.submitWhenSynced)
          'submittedAt': DateTime.now().toIso8601String(),
      };
      await submissions.saveAnswers(
        submissionId: submissionId,
        projectId: draft.projectId,
        answersJson: jsonEncode(payload),
      );

      final uploadedMedia = <LocalMedia>[];
      var answers = Map<String, dynamic>.from(draft.answers);
      for (final media in draft.media) {
        var next = media;
        if (!media.uploaded) {
          final previousPhotoId = _answerPhotoId(answers, media.fieldId) ??
              media.replacesPhotoId;
          final uploaded = await submissions.uploadMedia(
            submissionId: submissionId,
            projectId: draft.projectId,
            media: media,
          );
          next = media.copyWith(
            uploaded: true,
            photoId: uploaded.id,
          );
          answers = _answersWithPhoto(
            answers,
            fieldId: media.fieldId,
            photo: uploaded,
            fileName: media.fileName,
            mimeType: media.mimeType,
            sizeBytes: media.sizeBytes,
            latitude: media.latitude,
            longitude: media.longitude,
          );
          draft = draft.copyWith(answers: answers);
          if (previousPhotoId != null &&
              previousPhotoId.isNotEmpty &&
              previousPhotoId != uploaded.id) {
            await submissions.deletePhoto(
              photoId: previousPhotoId,
              projectId: draft.projectId,
            );
          }
        } else {
          next = media.copyWith(uploaded: true);
        }
        uploadedMedia.add(next);
        draft = draft.copyWith(
          media: uploadedMedia +
              draft.media.skip(uploadedMedia.length).toList(),
          answers: answers,
          updatedAt: DateTime.now(),
        );
        await database.saveDraft(draft);
      }

      if (draft.submitWhenSynced) {
        await submissions.submit(
          submissionId: submissionId,
          projectId: draft.projectId,
        );
      }

      // Persist answersJson again once photoIds are known.
      await submissions.saveAnswers(
        submissionId: submissionId,
        projectId: draft.projectId,
        answersJson: jsonEncode({
          'answers': _sanitise(answers),
          'schemaVersion': _schemaVersion(draft.surveyJson),
          'savedAt': DateTime.now().toIso8601String(),
          if (draft.submitWhenSynced)
            'submittedAt': DateTime.now().toIso8601String(),
        }),
      );

      draft = draft.copyWith(
        serverSubmissionId: submissionId,
        media: uploadedMedia,
        answers: answers,
        syncState: DraftSyncState.synced,
        error: '',
        updatedAt: DateTime.now(),
      );
      await database.saveDraft(draft);
      return draft;
    } catch (error) {
      draft = draft.copyWith(
        syncState: DraftSyncState.syncFailed,
        error: '$error',
        updatedAt: DateTime.now(),
      );
      await database.saveDraft(draft);
      rethrow;
    }
  }

  String? _answerPhotoId(Map<String, dynamic> answers, String fieldId) {
    final value = answers[fieldId];
    if (value is Map) {
      final id = '${value['photoId'] ?? value['id'] ?? ''}'.trim();
      return id.isEmpty ? null : id;
    }
    return null;
  }

  Map<String, dynamic> _answersWithPhoto(
    Map<String, dynamic> answers, {
    required String fieldId,
    required SubmissionPhoto photo,
    required String fileName,
    required String mimeType,
    required int sizeBytes,
    double? latitude,
    double? longitude,
  }) {
    final existing = answers[fieldId];
    final map = existing is Map
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{};
    map['fileName'] = fileName.isNotEmpty ? fileName : photo.fileName;
    map['fileType'] = mimeType;
    map['size'] = sizeBytes;
    if (photo.id.isNotEmpty) map['photoId'] = photo.id;
    if (photo.fileUrl.isNotEmpty) {
      map['url'] = photo.fileUrl;
      map['photoUrl'] = photo.fileUrl;
    }
    if (latitude != null) map['latitude'] = latitude;
    if (longitude != null) map['longitude'] = longitude;
    return {...answers, fieldId: map};
  }

  (double, double)? _bestLocation(LocalDraft draft) {
    for (final media in draft.media) {
      if (media.latitude != null &&
          media.longitude != null &&
          !(media.latitude == 0 && media.longitude == 0)) {
        return (media.latitude!, media.longitude!);
      }
    }

    final fromAnswers = locationFromAnswers(draft.answers);
    if (fromAnswers != null) {
      return (fromAnswers.latitude, fromAnswers.longitude);
    }
    return null;
  }

  dynamic _sanitise(dynamic value) {
    if (value is Map) {
      return value.map(
        (key, item) => MapEntry('$key', _sanitise(item)),
      )
        ..removeWhere((key, _) => key.startsWith('_'));
    }
    if (value is List) return value.map(_sanitise).toList();
    return value;
  }

  int _schemaVersion(String surveyJson) {
    try {
      final map = asMap(jsonDecode(surveyJson));
      return int.tryParse('${map['version'] ?? 1}') ?? 1;
    } catch (_) {
      return 1;
    }
  }
}
