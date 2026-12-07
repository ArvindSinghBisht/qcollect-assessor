import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/core/draft_label.dart';
import 'package:qcollect_assessor/src/core/models.dart';

LocalDraft _local({
  required String id,
  required String formId,
  String serverSubmissionId = '',
  String? siteName,
  DraftSyncState syncState = DraftSyncState.synced,
}) {
  return LocalDraft(
    id: id,
    projectId: 'p1',
    formId: formId,
    formName: 'Road Site Check Form',
    surveyJson: '{}',
    answers: {
      if (siteName != null) 'site_name': siteName,
    },
    media: const [],
    serverSubmissionId: serverSubmissionId,
    syncState: syncState,
    submitWhenSynced: false,
    createdAt: DateTime(2026, 12, 7),
    updatedAt: DateTime(2026, 12, 7),
    error: '',
  );
}

SubmissionSummary _server({
  required String id,
  required String formId,
  String formName = 'Road Site Check Form',
}) {
  return SubmissionSummary(
    id: id,
    formId: formId,
    formName: formName,
    accessorId: 'a1',
    accessorName: 'Assessor',
    status: 'DRAFT',
    latitude: 28.6,
    longitude: 77.2,
    submittedAt: null,
  );
}

void main() {
  test('dedupe drops server row matching local serverSubmissionId', () {
    final local = [
      _local(
        id: 'local-uuid',
        formId: 'form-1',
        serverSubmissionId: 'sub-1',
        siteName: 'InstallSite A',
      ),
    ];
    final server = [
      _server(id: 'sub-1', formId: 'form-1'),
      _server(id: 'sub-2', formId: 'form-1'),
    ];

    final kept = dedupeServerDrafts(local: local, server: server);
    expect(kept.map((item) => item.id), ['sub-2']);
  });

  test('dedupe drops server row matching local draft id', () {
    final local = [
      _local(
        id: 'sub-1',
        formId: 'form-1',
        serverSubmissionId: 'sub-1',
        siteName: 'InstallSite A',
      ),
    ];
    final server = [_server(id: 'sub-1', formId: 'form-1')];

    final kept = dedupeServerDrafts(local: local, server: server);
    expect(kept, isEmpty);
  });

  test('dedupe drops server row with same formId + siteName as SYNCED local', () {
    final local = [
      _local(
        id: 'local-uuid',
        formId: 'form-1',
        serverSubmissionId: 'sub-odd',
        siteName: 'InstallSite 20261207-1033',
      ),
    ];
    final server = [
      _server(id: 'sub-other', formId: 'form-1'),
      _server(id: 'sub-keep', formId: 'form-1'),
    ];

    final kept = dedupeServerDrafts(
      local: local,
      server: server,
      localSiteNames: {
        'local-uuid': 'InstallSite 20261207-1033',
      },
      serverSiteNames: {
        'sub-other': 'InstallSite 20261207-1033',
        'sub-keep': 'ExploreSite X',
      },
    );

    expect(kept.map((item) => item.id), ['sub-keep']);
  });

  test('SubmissionSummary reads submissionId when id is absent', () {
    final summary = SubmissionSummary.fromJson({
      'submissionId': 'sub-from-alias',
      'formId': 'form-1',
      'status': 'DRAFT',
    });
    expect(summary.id, 'sub-from-alias');
  });
}
