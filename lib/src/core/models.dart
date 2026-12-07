import 'dart:convert';
import 'dart:typed_data';

Map<String, dynamic> asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  return <String, dynamic>{};
}

List<dynamic> asList(dynamic value) => value is List ? value : <dynamic>[];

class ApiEnvelope<T> {
  const ApiEnvelope({required this.success, required this.message, this.data});
  final bool success;
  final String message;
  final T? data;
}

class ProjectMembership {
  const ProjectMembership({
    required this.projectId,
    required this.projectName,
    required this.role,
  });

  final String projectId;
  final String projectName;
  final String role;

  bool get isAccessor => role.trim().toUpperCase() == 'ACCESSOR';

  factory ProjectMembership.fromJson(Map<String, dynamic> json) {
    return ProjectMembership(
      projectId: '${json['projectId'] ?? ''}',
      projectName: '${json['projectName'] ?? json['name'] ?? 'Unnamed project'}',
      role: '${json['role'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'projectName': projectName,
        'role': role,
      };
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.userId,
    required this.tenantId,
    required this.systemRole,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.projects,
  });

  final String accessToken;
  final String userId;
  final String tenantId;
  final String systemRole;
  final String firstName;
  final String lastName;
  final String email;
  final List<ProjectMembership> projects;

  String get fullName {
    final value = '$firstName $lastName'.trim();
    return value.isEmpty ? email : value;
  }

  List<ProjectMembership> get accessorProjects =>
      projects.where((project) => project.isAccessor).toList(growable: false);

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final nestedUser = asMap(json['user']);
    final merged = <String, dynamic>{...nestedUser, ...json};
    return AuthSession(
      accessToken: '${merged['accessToken'] ?? ''}',
      userId: '${merged['userId'] ?? ''}',
      tenantId: '${merged['tenantId'] ?? ''}',
      systemRole: '${merged['systemRole'] ?? merged['role'] ?? ''}',
      firstName: '${merged['firstName'] ?? ''}',
      lastName: '${merged['lastName'] ?? ''}',
      email: '${merged['email'] ?? ''}',
      projects: asList(merged['projects'])
          .map((item) => ProjectMembership.fromJson(asMap(item)))
          .where((item) => item.projectId.isNotEmpty)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'accessToken': accessToken,
        'userId': userId,
        'tenantId': tenantId,
        'systemRole': systemRole,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'projects': projects.map((item) => item.toJson()).toList(),
      };

  String encode() => jsonEncode(toJson());
  static AuthSession decode(String value) =>
      AuthSession.fromJson(asMap(jsonDecode(value)));
}

class AssignedForm {
  const AssignedForm({
    required this.formId,
    required this.formName,
    required this.projectId,
    required this.projectName,
    required this.version,
  });
  final String formId;
  final String formName;
  final String projectId;
  final String projectName;
  final int version;

  factory AssignedForm.fromJson(Map<String, dynamic> json) => AssignedForm(
        formId: '${json['formId'] ?? json['id'] ?? ''}',
        formName: '${json['formName'] ?? json['name'] ?? 'Untitled form'}',
        projectId: '${json['projectId'] ?? ''}',
        projectName: '${json['projectName'] ?? ''}',
        version: int.tryParse('${json['version'] ?? 1}') ?? 1,
      );
}

class PublishedSurvey {
  const PublishedSurvey({
    required this.formId,
    required this.projectId,
    required this.formName,
    required this.version,
    required this.surveyJson,
  });
  final String formId;
  final String projectId;
  final String formName;
  final int version;
  final String surveyJson;

  factory PublishedSurvey.fromJson(Map<String, dynamic> json) => PublishedSurvey(
        formId: '${json['formId'] ?? ''}',
        projectId: '${json['projectId'] ?? ''}',
        formName: '${json['formName'] ?? 'Assigned form'}',
        version: int.tryParse('${json['version'] ?? 1}') ?? 1,
        surveyJson: '${json['surveyJson'] ?? ''}',
      );
}

class SubmissionSummary {
  const SubmissionSummary({
    required this.id,
    required this.formId,
    required this.formName,
    required this.accessorId,
    required this.accessorName,
    required this.status,
    required this.latitude,
    required this.longitude,
    required this.submittedAt,
  });
  final String id;
  final String formId;
  final String formName;
  final String accessorId;
  final String accessorName;
  final String status;
  final double? latitude;
  final double? longitude;
  final DateTime? submittedAt;

  factory SubmissionSummary.fromJson(Map<String, dynamic> json) {
    return SubmissionSummary(
      id: '${json['id'] ?? json['submissionId'] ?? ''}',
      formId: '${json['formId'] ?? ''}',
      formName: '${json['formName'] ?? ''}',
      accessorId: '${json['accessorId'] ?? ''}',
      accessorName: '${json['accessorName'] ?? ''}',
      status: '${json['status'] ?? 'DRAFT'}',
      latitude: double.tryParse('${json['latitude'] ?? ''}'),
      longitude: double.tryParse('${json['longitude'] ?? ''}'),
      submittedAt: DateTime.tryParse('${json['submittedAt'] ?? ''}'),
    );
  }
}

class SubmissionPhoto {
  const SubmissionPhoto({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    this.latitude,
    this.longitude,
  });
  final String id;
  final String fileName;
  final String fileUrl;
  final double? latitude;
  final double? longitude;

  factory SubmissionPhoto.fromJson(Map<String, dynamic> json) => SubmissionPhoto(
        id: '${json['id'] ?? ''}',
        fileName: '${json['fileName'] ?? ''}',
        fileUrl: '${json['fileUrl'] ?? json['photoUrl'] ?? json['url'] ?? ''}',
        latitude: double.tryParse('${json['latitude'] ?? ''}'),
        longitude: double.tryParse('${json['longitude'] ?? ''}'),
      );
}

class SubmissionSurveyData {
  const SubmissionSurveyData({
    required this.submissionId,
    required this.formId,
    required this.surveyJson,
    required this.answersJson,
  });
  final String submissionId;
  final String formId;
  final String surveyJson;
  final String answersJson;

  factory SubmissionSurveyData.fromJson(Map<String, dynamic> json) =>
      SubmissionSurveyData(
        submissionId: '${json['submissionId'] ?? ''}',
        formId: '${json['formId'] ?? ''}',
        surveyJson: '${json['surveyJson'] ?? ''}',
        answersJson: '${json['answersJson'] ?? ''}',
      );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.read,
    required this.createdAt,
  });
  final String id;
  final String title;
  final String message;
  final String type;
  final bool read;
  final DateTime? createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: '${json['id'] ?? ''}',
        title: '${json['title'] ?? json['subject'] ?? 'Notification'}',
        message: '${json['message'] ?? json['body'] ?? ''}',
        type: '${json['type'] ?? ''}',
        read: json['read'] == true || json['isRead'] == true,
        createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}'),
      );
}

class AccessorDashboard {
  const AccessorDashboard({
    required this.totalSubmissions,
    required this.draft,
    required this.submitted,
    required this.approved,
    required this.rejected,
  });
  final int totalSubmissions;
  final int draft;
  final int submitted;
  final int approved;
  final int rejected;

  factory AccessorDashboard.fromJson(Map<String, dynamic> json) =>
      AccessorDashboard(
        totalSubmissions: int.tryParse('${json['totalSubmissions'] ?? 0}') ?? 0,
        draft: int.tryParse('${json['draft'] ?? 0}') ?? 0,
        submitted: int.tryParse('${json['submitted'] ?? 0}') ?? 0,
        approved: int.tryParse('${json['approved'] ?? 0}') ?? 0,
        rejected: int.tryParse('${json['rejected'] ?? 0}') ?? 0,
      );
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.profilePhoto,
    required this.lastLogin,
  });
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String profilePhoto;
  final DateTime? lastLogin;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: '${json['id'] ?? ''}',
        firstName: '${json['firstName'] ?? ''}',
        lastName: '${json['lastName'] ?? ''}',
        email: '${json['email'] ?? ''}',
        phone: '${json['phone'] ?? ''}',
        profilePhoto: '${json['profilePhoto'] ?? ''}',
        lastLogin: DateTime.tryParse('${json['lastLogin'] ?? ''}'),
      );
}

class LocalMedia {
  const LocalMedia({
    required this.fieldId,
    required this.path,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
    this.bytes,
    this.latitude,
    this.longitude,
    this.uploaded = false,
    this.photoId,
    this.replacesPhotoId,
  });

  final String fieldId;
  final String path;
  final String fileName;
  final String mimeType;
  final int sizeBytes;

  /// Preview/upload payload. On web (no durable local paths) this is also
  /// persisted as base64 in draft JSON so resume can restore the thumbnail.
  final Uint8List? bytes;
  final double? latitude;
  final double? longitude;
  final bool uploaded;

  /// Server photo id after upload (used for hydrate + replace-on-retake).
  final String? photoId;

  /// Previous server photo id this retake should replace/delete on sync.
  final String? replacesPhotoId;

  LocalMedia copyWith({
    bool? uploaded,
    Uint8List? bytes,
    String? photoId,
    String? replacesPhotoId,
  }) =>
      LocalMedia(
        fieldId: fieldId,
        path: path,
        fileName: fileName,
        mimeType: mimeType,
        sizeBytes: sizeBytes,
        bytes: bytes ?? this.bytes,
        latitude: latitude,
        longitude: longitude,
        uploaded: uploaded ?? this.uploaded,
        photoId: photoId ?? this.photoId,
        replacesPhotoId: replacesPhotoId ?? this.replacesPhotoId,
      );

  factory LocalMedia.fromJson(Map<String, dynamic> json) {
    Uint8List? bytes;
    final encoded = '${json['bytesBase64'] ?? ''}'.trim();
    if (encoded.isNotEmpty) {
      try {
        bytes = base64Decode(encoded);
      } catch (_) {
        bytes = null;
      }
    }
    final photoId = '${json['photoId'] ?? ''}'.trim();
    final replaces = '${json['replacesPhotoId'] ?? ''}'.trim();
    return LocalMedia(
      fieldId: '${json['fieldId'] ?? ''}',
      path: '${json['path'] ?? ''}',
      fileName: '${json['fileName'] ?? ''}',
      mimeType: '${json['mimeType'] ?? ''}',
      sizeBytes: int.tryParse('${json['sizeBytes'] ?? 0}') ?? 0,
      bytes: bytes,
      latitude: double.tryParse('${json['latitude'] ?? ''}'),
      longitude: double.tryParse('${json['longitude'] ?? ''}'),
      uploaded: json['uploaded'] == true,
      photoId: photoId.isEmpty ? null : photoId,
      replacesPhotoId: replaces.isEmpty ? null : replaces,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'fieldId': fieldId,
      'path': path,
      'fileName': fileName,
      'mimeType': mimeType,
      'sizeBytes': sizeBytes,
      'latitude': latitude,
      'longitude': longitude,
      'uploaded': uploaded,
      if (photoId != null && photoId!.isNotEmpty) 'photoId': photoId,
      if (replacesPhotoId != null && replacesPhotoId!.isNotEmpty)
        'replacesPhotoId': replacesPhotoId,
    };
    // Cap persisted preview payload (~1.5MB raw) so draft JSON stays usable.
    final payload = bytes;
    if (payload != null &&
        payload.isNotEmpty &&
        payload.length <= 1500 * 1024) {
      map['bytesBase64'] = base64Encode(payload);
    }
    return map;
  }
}

enum DraftSyncState {
  localDraft,
  readyToSync,
  syncing,
  syncFailed,
  synced,
}

class LocalDraft {
  const LocalDraft({
    required this.id,
    required this.projectId,
    required this.formId,
    required this.formName,
    required this.surveyJson,
    required this.answers,
    required this.media,
    required this.serverSubmissionId,
    required this.syncState,
    required this.submitWhenSynced,
    required this.createdAt,
    required this.updatedAt,
    required this.error,
  });

  final String id;
  final String projectId;
  final String formId;
  final String formName;
  final String surveyJson;
  final Map<String, dynamic> answers;
  final List<LocalMedia> media;
  final String serverSubmissionId;
  final DraftSyncState syncState;
  final bool submitWhenSynced;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String error;

  LocalDraft copyWith({
    String? serverSubmissionId,
    DraftSyncState? syncState,
    bool? submitWhenSynced,
    List<LocalMedia>? media,
    Map<String, dynamic>? answers,
    String? error,
    DateTime? updatedAt,
  }) =>
      LocalDraft(
        id: id,
        projectId: projectId,
        formId: formId,
        formName: formName,
        surveyJson: surveyJson,
        answers: answers ?? this.answers,
        media: media ?? this.media,
        serverSubmissionId: serverSubmissionId ?? this.serverSubmissionId,
        syncState: syncState ?? this.syncState,
        submitWhenSynced: submitWhenSynced ?? this.submitWhenSynced,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        error: error ?? this.error,
      );

  factory LocalDraft.fromDb(Map<String, dynamic> row) => LocalDraft(
        id: '${row['id']}',
        projectId: '${row['project_id']}',
        formId: '${row['form_id']}',
        formName: '${row['form_name']}',
        surveyJson: '${row['survey_json']}',
        answers: asMap(jsonDecode('${row['answers_json']}')),
        media: asList(jsonDecode('${row['media_json']}'))
            .map((item) => LocalMedia.fromJson(asMap(item)))
            .toList(),
        serverSubmissionId: '${row['server_submission_id'] ?? ''}',
        syncState: DraftSyncState.values.firstWhere(
          (value) => value.name == '${row['sync_state']}',
          orElse: () => DraftSyncState.localDraft,
        ),
        submitWhenSynced: (row['submit_when_synced'] as int? ?? 0) == 1,
        createdAt: DateTime.tryParse('${row['created_at']}') ?? DateTime.now(),
        updatedAt: DateTime.tryParse('${row['updated_at']}') ?? DateTime.now(),
        error: '${row['error'] ?? ''}',
      );

  Map<String, dynamic> toDb() => {
        'id': id,
        'project_id': projectId,
        'form_id': formId,
        'form_name': formName,
        'survey_json': surveyJson,
        'answers_json': jsonEncode(answers),
        'media_json': jsonEncode(media.map((item) => item.toJson()).toList()),
        'server_submission_id': serverSubmissionId,
        'sync_state': syncState.name,
        'submit_when_synced': submitWhenSynced ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'error': error,
      };
}
