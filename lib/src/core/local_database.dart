import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:qcollect_assessor/src/core/models.dart';
import 'package:sqflite/sqflite.dart';

class LocalDatabase {
  Database? _database;
  final Map<String, PublishedSurvey> _webForms = {};
  final Map<String, LocalDraft> _webDrafts = {};

  Future<void> initialise() async {
    // sqflite is an Android/iOS desktop plugin and cannot initialise in a
    // browser. For Chrome preview builds, keep drafts and cached forms in
    // memory for the lifetime of the tab. Native Android/iOS builds continue
    // to use the persistent SQLite database below.
    if (kIsWeb) return;
    if (_database != null) return;
    final path = p.join(await getDatabasesPath(), 'qcollect_assessor.db');
    _database = await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cached_forms(
            form_id TEXT PRIMARY KEY,
            project_id TEXT NOT NULL,
            form_name TEXT NOT NULL,
            version INTEGER NOT NULL,
            survey_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE drafts(
            id TEXT PRIMARY KEY,
            project_id TEXT NOT NULL,
            form_id TEXT NOT NULL,
            form_name TEXT NOT NULL,
            survey_json TEXT NOT NULL,
            answers_json TEXT NOT NULL,
            media_json TEXT NOT NULL,
            server_submission_id TEXT,
            sync_state TEXT NOT NULL,
            submit_when_synced INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            error TEXT
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_drafts_project ON drafts(project_id)',
        );
        await db.execute(
          'CREATE INDEX idx_drafts_sync_state ON drafts(sync_state)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE drafts ADD COLUMN error TEXT');
        }
      },
    );
  }

  Database get db {
    final value = _database;
    if (value == null) {
      throw StateError('Local database is not initialised');
    }
    return value;
  }

  Future<void> cacheSurvey(PublishedSurvey survey) async {
    if (kIsWeb) {
      _webForms[survey.formId] = survey;
      return;
    }
    await db.insert(
      'cached_forms',
      {
        'form_id': survey.formId,
        'project_id': survey.projectId,
        'form_name': survey.formName,
        'version': survey.version,
        'survey_json': survey.surveyJson,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<PublishedSurvey?> getCachedSurvey(String formId) async {
    if (kIsWeb) return _webForms[formId];
    final rows = await db.query(
      'cached_forms',
      where: 'form_id = ?',
      whereArgs: [formId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return PublishedSurvey(
      formId: '${row['form_id']}',
      projectId: '${row['project_id']}',
      formName: '${row['form_name']}',
      version: row['version'] as int? ?? 1,
      surveyJson: '${row['survey_json']}',
    );
  }

  Future<List<AssignedForm>> listCachedForms(String projectId) async {
    if (kIsWeb) {
      return _webForms.values
          .where((survey) => survey.projectId == projectId)
          .map(
            (survey) => AssignedForm(
              formId: survey.formId,
              formName: survey.formName,
              projectId: survey.projectId,
              projectName: '',
              version: survey.version,
            ),
          )
          .toList()
        ..sort(
          (a, b) => a.formName
              .toLowerCase()
              .compareTo(b.formName.toLowerCase()),
        );
    }
    final rows = await db.query(
      'cached_forms',
      where: 'project_id = ?',
      whereArgs: [projectId],
      orderBy: 'form_name COLLATE NOCASE',
    );
    return rows
        .map(
          (row) => AssignedForm(
            formId: '${row['form_id']}',
            formName: '${row['form_name']}',
            projectId: '${row['project_id']}',
            projectName: '',
            version: row['version'] as int? ?? 1,
          ),
        )
        .toList();
  }

  Future<void> saveDraft(LocalDraft draft) async {
    if (kIsWeb) {
      _webDrafts[draft.id] = draft;
      return;
    }
    await db.insert(
      'drafts',
      draft.toDb(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<LocalDraft?> getDraft(String id) async {
    if (kIsWeb) return _webDrafts[id];
    final rows = await db.query(
      'drafts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : LocalDraft.fromDb(rows.first);
  }

  Future<List<LocalDraft>> listDrafts(
    String projectId, {
    bool includeSynced = false,
  }) async {
    if (kIsWeb) {
      final drafts = _webDrafts.values
          .where(
            (draft) =>
                draft.projectId == projectId &&
                (includeSynced || draft.syncState != DraftSyncState.synced),
          )
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return drafts;
    }
    final where = includeSynced
        ? 'project_id = ?'
        : 'project_id = ? AND sync_state != ?';
    final args = includeSynced
        ? <Object?>[projectId]
        : <Object?>[projectId, DraftSyncState.synced.name];
    final rows = await db.query(
      'drafts',
      where: where,
      whereArgs: args,
      orderBy: 'updated_at DESC',
    );
    return rows.map(LocalDraft.fromDb).toList();
  }

  Future<List<LocalDraft>> listPendingSync(String projectId) async {
    if (kIsWeb) {
      return _webDrafts.values
          .where(
            (draft) =>
                draft.projectId == projectId &&
                (draft.syncState == DraftSyncState.readyToSync ||
                    draft.syncState == DraftSyncState.syncFailed),
          )
          .toList()
        ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    }
    final rows = await db.query(
      'drafts',
      where: 'project_id = ? AND sync_state IN (?, ?)',
      whereArgs: [
        projectId,
        DraftSyncState.readyToSync.name,
        DraftSyncState.syncFailed.name,
      ],
      orderBy: 'updated_at ASC',
    );
    return rows.map(LocalDraft.fromDb).toList();
  }

  Future<void> deleteDraft(String id) async {
    if (kIsWeb) {
      _webDrafts.remove(id);
      return;
    }
    await db.delete('drafts', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> pendingCount(String projectId) async {
    if (kIsWeb) {
      return _webDrafts.values
          .where(
            (draft) =>
                draft.projectId == projectId &&
                draft.syncState != DraftSyncState.synced,
          )
          .length;
    }
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM drafts '
      'WHERE project_id = ? AND sync_state != ?',
      [projectId, DraftSyncState.synced.name],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> clearProjectCache(String projectId) async {
    if (kIsWeb) {
      _webForms.removeWhere((_, survey) => survey.projectId == projectId);
      return;
    }
    await db.delete(
      'cached_forms',
      where: 'project_id = ?',
      whereArgs: [projectId],
    );
  }

  Future<void> clearAll() async {
    if (kIsWeb) {
      _webForms.clear();
      _webDrafts.clear();
      return;
    }
    await db.delete('cached_forms');
    await db.delete('drafts');
  }

  Future<String> exportDraftJson(String id) async {
    final draft = await getDraft(id);
    return draft == null ? '{}' : jsonEncode(draft.toDb());
  }
}
