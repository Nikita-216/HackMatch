import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../core/seed_data.dart';

class DatabaseHelper {
  DatabaseHelper({
    this._factory,
    this._customPath,
  });

  static final DatabaseHelper instance = DatabaseHelper();

  final DatabaseFactory? _factory;
  final String? _customPath;
  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    final opened = await _open();
    _database = opened;
    return opened;
  }

  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final dbPath = _customPath ??
        p.join(await factory.getDatabasesPath(), AppConstants.dbName);

    final db = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: AppConstants.dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await createSchema(db);
          await seedIfEmpty(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          await upgradeSchema(db, oldVersion, newVersion);
        },
      ),
    );
    return db;
  }

  static Future<void> upgradeSchema(
    DatabaseExecutor db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2 && newVersion >= 2) {
      final info = await db.rawQuery(
        'PRAGMA table_info(${AppConstants.tableStudents})',
      );
      final hasInterests = info.any((row) => row['name'] == 'interests_json');
      if (!hasInterests) {
        await db.execute(
          "ALTER TABLE ${AppConstants.tableStudents} ADD COLUMN interests_json TEXT NOT NULL DEFAULT '[]'",
        );
      }
    }

    if (oldVersion < 3 && newVersion >= 3) {
      final teamInfo = await db.rawQuery(
        'PRAGMA table_info(${AppConstants.tableTeams})',
      );
      final hasLeaderId = teamInfo.any((row) => row['name'] == 'leader_id');
      if (!hasLeaderId) {
        await db.execute(
          'ALTER TABLE ${AppConstants.tableTeams} ADD COLUMN leader_id TEXT',
        );
        await db.execute(
          'UPDATE ${AppConstants.tableTeams} SET leader_id = created_by WHERE leader_id IS NULL',
        );
      }

      // Rebuild team_members to expand status CHECK constraint and add
      // invited_by / updated_at without creating duplicate tables.
      final memberInfo = await db.rawQuery(
        'PRAGMA table_info(${AppConstants.tableTeamMembers})',
      );
      final hasInvitedBy = memberInfo.any((row) => row['name'] == 'invited_by');
      final hasUpdatedAt = memberInfo.any((row) => row['name'] == 'updated_at');

      await db.execute('PRAGMA foreign_keys = OFF');
      try {
        await db.execute('''
          CREATE TABLE team_members_v3 (
            id         TEXT PRIMARY KEY,
            team_id    TEXT NOT NULL,
            student_id TEXT NOT NULL,
            role       TEXT NOT NULL,
            status     TEXT NOT NULL DEFAULT 'member'
                       CHECK (status IN ('member', 'invited', 'requested', 'rejected', 'cancelled')),
            invited_by TEXT,
            created_at TEXT NOT NULL,
            joined_at  TEXT,
            updated_at TEXT,
            UNIQUE(team_id, student_id),
            FOREIGN KEY (team_id) REFERENCES ${AppConstants.tableTeams}(id) ON DELETE CASCADE,
            FOREIGN KEY (student_id) REFERENCES ${AppConstants.tableStudents}(id) ON DELETE CASCADE,
            FOREIGN KEY (invited_by) REFERENCES ${AppConstants.tableStudents}(id) ON DELETE SET NULL
          )
        ''');

        final invitedByExpr = hasInvitedBy ? 'invited_by' : 'NULL';
        final updatedAtExpr = hasUpdatedAt ? 'updated_at' : 'created_at';
        await db.execute('''
          INSERT INTO team_members_v3
            (id, team_id, student_id, role, status, invited_by, created_at, joined_at, updated_at)
          SELECT
            id, team_id, student_id, role, status, $invitedByExpr, created_at, joined_at, $updatedAtExpr
          FROM ${AppConstants.tableTeamMembers}
        ''');

        await db.execute('DROP TABLE ${AppConstants.tableTeamMembers}');
        await db.execute(
          'ALTER TABLE team_members_v3 RENAME TO ${AppConstants.tableTeamMembers}',
        );
        await db.execute(
          'CREATE INDEX idx_team_members_team ON ${AppConstants.tableTeamMembers}(team_id)',
        );
        await db.execute(
          'CREATE INDEX idx_team_members_student ON ${AppConstants.tableTeamMembers}(student_id)',
        );
        await db.execute(
          'CREATE INDEX idx_team_members_status ON ${AppConstants.tableTeamMembers}(status)',
        );
      } finally {
        await db.execute('PRAGMA foreign_keys = ON');
      }
    }
  }

  static Future<void> createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.tableStudents} (
        id              TEXT PRIMARY KEY,
        name            TEXT NOT NULL,
        email           TEXT NOT NULL UNIQUE,
        college         TEXT NOT NULL,
        year_of_study   INTEGER NOT NULL CHECK (year_of_study BETWEEN 1 AND 6),
        primary_role    TEXT NOT NULL,
        skills_json     TEXT NOT NULL DEFAULT '[]',
        interests_json  TEXT NOT NULL DEFAULT '[]',
        bio             TEXT NOT NULL DEFAULT '',
        github_url      TEXT NOT NULL DEFAULT '',
        availability    TEXT NOT NULL DEFAULT 'available'
                        CHECK (availability IN ('available', 'open_to_invites', 'busy')),
        is_current_user INTEGER NOT NULL DEFAULT 0 CHECK (is_current_user IN (0, 1)),
        created_at      TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX idx_students_single_current
        ON ${AppConstants.tableStudents}(is_current_user)
        WHERE is_current_user = 1
    ''');
    await db.execute(
      'CREATE INDEX idx_students_role ON ${AppConstants.tableStudents}(primary_role)',
    );
    await db.execute(
      'CREATE INDEX idx_students_availability ON ${AppConstants.tableStudents}(availability)',
    );

    await db.execute('''
      CREATE TABLE ${AppConstants.tableHackathons} (
        id                    TEXT PRIMARY KEY,
        title                 TEXT NOT NULL,
        organizer             TEXT NOT NULL,
        mode                  TEXT NOT NULL CHECK (mode IN ('online', 'in_person', 'hybrid')),
        location              TEXT NOT NULL DEFAULT 'Online',
        registration_deadline TEXT NOT NULL,
        start_date            TEXT NOT NULL,
        end_date              TEXT NOT NULL,
        prize_pool            TEXT NOT NULL DEFAULT '',
        tracks_json           TEXT NOT NULL DEFAULT '[]',
        description           TEXT NOT NULL DEFAULT '',
        rules                 TEXT NOT NULL DEFAULT '',
        registration_status   TEXT NOT NULL DEFAULT 'none'
                              CHECK (registration_status IN ('none', 'interested', 'registered', 'submitted')),
        is_bookmarked         INTEGER NOT NULL DEFAULT 0 CHECK (is_bookmarked IN (0, 1)),
        user_notes            TEXT NOT NULL DEFAULT '',
        is_custom             INTEGER NOT NULL DEFAULT 0 CHECK (is_custom IN (0, 1)),
        created_at            TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_hackathons_deadline ON ${AppConstants.tableHackathons}(registration_deadline)',
    );
    await db.execute(
      'CREATE INDEX idx_hackathons_status ON ${AppConstants.tableHackathons}(registration_status)',
    );
    await db.execute(
      'CREATE INDEX idx_hackathons_mode ON ${AppConstants.tableHackathons}(mode)',
    );

    await db.execute('''
      CREATE TABLE ${AppConstants.tableTeams} (
        id           TEXT PRIMARY KEY,
        hackathon_id TEXT NOT NULL,
        name         TEXT NOT NULL,
        target_track TEXT NOT NULL DEFAULT '',
        idea_summary TEXT NOT NULL DEFAULT '',
        invite_code  TEXT NOT NULL UNIQUE,
        max_members  INTEGER NOT NULL DEFAULT 4 CHECK (max_members BETWEEN 2 AND 8),
        created_by   TEXT NOT NULL,
        leader_id    TEXT,
        created_at   TEXT NOT NULL,
        FOREIGN KEY (hackathon_id) REFERENCES ${AppConstants.tableHackathons}(id) ON DELETE CASCADE,
        FOREIGN KEY (created_by) REFERENCES ${AppConstants.tableStudents}(id) ON DELETE RESTRICT,
        FOREIGN KEY (leader_id) REFERENCES ${AppConstants.tableStudents}(id) ON DELETE SET NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_teams_hackathon ON ${AppConstants.tableTeams}(hackathon_id)',
    );

    await db.execute('''
      CREATE TABLE ${AppConstants.tableTeamMembers} (
        id         TEXT PRIMARY KEY,
        team_id    TEXT NOT NULL,
        student_id TEXT NOT NULL,
        role       TEXT NOT NULL,
        status     TEXT NOT NULL DEFAULT 'member'
                   CHECK (status IN ('member', 'invited', 'requested', 'rejected', 'cancelled')),
        invited_by TEXT,
        created_at TEXT NOT NULL,
        joined_at  TEXT,
        updated_at TEXT,
        UNIQUE(team_id, student_id),
        FOREIGN KEY (team_id) REFERENCES ${AppConstants.tableTeams}(id) ON DELETE CASCADE,
        FOREIGN KEY (student_id) REFERENCES ${AppConstants.tableStudents}(id) ON DELETE CASCADE,
        FOREIGN KEY (invited_by) REFERENCES ${AppConstants.tableStudents}(id) ON DELETE SET NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_team_members_team ON ${AppConstants.tableTeamMembers}(team_id)',
    );
    await db.execute(
      'CREATE INDEX idx_team_members_student ON ${AppConstants.tableTeamMembers}(student_id)',
    );
    await db.execute(
      'CREATE INDEX idx_team_members_status ON ${AppConstants.tableTeamMembers}(status)',
    );

    await db.execute('''
      CREATE TABLE ${AppConstants.tableTasks} (
        id           TEXT PRIMARY KEY,
        hackathon_id TEXT NOT NULL,
        team_id      TEXT,
        assignee_id  TEXT,
        title        TEXT NOT NULL,
        description  TEXT NOT NULL DEFAULT '',
        category     TEXT NOT NULL DEFAULT 'build'
                     CHECK (category IN ('setup', 'build', 'design', 'pitch', 'submit')),
        priority     TEXT NOT NULL DEFAULT 'medium'
                     CHECK (priority IN ('low', 'medium', 'high')),
        status       TEXT NOT NULL DEFAULT 'todo'
                     CHECK (status IN ('todo', 'in_progress', 'done')),
        due_date     TEXT,
        created_at   TEXT NOT NULL,
        FOREIGN KEY (hackathon_id) REFERENCES ${AppConstants.tableHackathons}(id) ON DELETE CASCADE,
        FOREIGN KEY (team_id) REFERENCES ${AppConstants.tableTeams}(id) ON DELETE SET NULL,
        FOREIGN KEY (assignee_id) REFERENCES ${AppConstants.tableStudents}(id) ON DELETE SET NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_tasks_hackathon ON ${AppConstants.tableTasks}(hackathon_id)',
    );
    await db.execute(
      'CREATE INDEX idx_tasks_team ON ${AppConstants.tableTasks}(team_id)',
    );
    await db.execute(
      'CREATE INDEX idx_tasks_status ON ${AppConstants.tableTasks}(status)',
    );

    await db.execute('''
      CREATE TABLE ${AppConstants.tableSubmissionItems} (
        id           TEXT PRIMARY KEY,
        hackathon_id TEXT NOT NULL,
        team_id      TEXT,
        label        TEXT NOT NULL,
        item_type    TEXT NOT NULL DEFAULT 'link'
                     CHECK (item_type IN ('repo', 'demo_video', 'deck', 'document', 'link', 'deployment')),
        url_or_value TEXT NOT NULL DEFAULT '',
        is_required  INTEGER NOT NULL DEFAULT 1 CHECK (is_required IN (0, 1)),
        is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
        notes        TEXT NOT NULL DEFAULT '',
        updated_at   TEXT NOT NULL,
        FOREIGN KEY (hackathon_id) REFERENCES ${AppConstants.tableHackathons}(id) ON DELETE CASCADE,
        FOREIGN KEY (team_id) REFERENCES ${AppConstants.tableTeams}(id) ON DELETE SET NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_submission_items_hackathon ON ${AppConstants.tableSubmissionItems}(hackathon_id)',
    );
    await db.execute(
      'CREATE INDEX idx_submission_items_team ON ${AppConstants.tableSubmissionItems}(team_id)',
    );

    await db.execute('''
      CREATE TABLE ${AppConstants.tablePastResults} (
        id            TEXT PRIMARY KEY,
        hackathon_id  TEXT,
        event_title   TEXT NOT NULL,
        team_name     TEXT NOT NULL DEFAULT '',
        project_title TEXT NOT NULL,
        track         TEXT NOT NULL DEFAULT '',
        placement     TEXT NOT NULL,
        prize_won     TEXT NOT NULL DEFAULT '',
        project_url   TEXT NOT NULL DEFAULT '',
        event_date    TEXT NOT NULL,
        takeaways     TEXT NOT NULL DEFAULT '',
        created_at    TEXT NOT NULL,
        FOREIGN KEY (hackathon_id) REFERENCES ${AppConstants.tableHackathons}(id) ON DELETE SET NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_past_results_date ON ${AppConstants.tablePastResults}(event_date)',
    );
  }

  static Future<void> seedIfEmpty(DatabaseExecutor db) async {
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM ${AppConstants.tableStudents}',
    );
    final existingCount = (result.first['count'] as int?) ?? 0;
    if (existingCount > 0) return;

    final batch = db.batch();
    for (final student in SeedData.students) {
      batch.insert(AppConstants.tableStudents, student.toDbMap());
    }
    for (final hackathon in SeedData.hackathons) {
      batch.insert(AppConstants.tableHackathons, hackathon.toDbMap());
    }
    for (final team in SeedData.teams) {
      batch.insert(AppConstants.tableTeams, team.toDbMap());
    }
    for (final member in SeedData.teamMembers) {
      batch.insert(AppConstants.tableTeamMembers, member.toDbMap());
    }
    for (final task in SeedData.tasks) {
      batch.insert(AppConstants.tableTasks, task.toDbMap());
    }
    for (final item in SeedData.submissionItems) {
      batch.insert(AppConstants.tableSubmissionItems, item.toDbMap());
    }
    for (final pastResult in SeedData.pastResults) {
      batch.insert(AppConstants.tablePastResults, pastResult.toDbMap());
    }
    await batch.commit(noResult: true);
  }

  Future<void> resetDemoData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(AppConstants.tableSubmissionItems);
      await txn.delete(AppConstants.tableTasks);
      await txn.delete(AppConstants.tableTeamMembers);
      await txn.delete(AppConstants.tableTeams);
      await txn.delete(AppConstants.tablePastResults);
      await txn.delete(AppConstants.tableHackathons);
      await txn.delete(AppConstants.tableStudents);
      await seedIfEmpty(txn);
    });
  }

  Future<void> close() async {
    final existing = _database;
    _database = null;
    if (existing != null && existing.isOpen) {
      await existing.close();
    }
  }
}
