import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import 'database_helper.dart';

class BackupValidationException implements Exception {
  const BackupValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ValidatedBackup {
  const ValidatedBackup({
    required this.formatVersion,
    required this.exportedAt,
    required this.tables,
  });

  final int formatVersion;
  final String exportedAt;
  final Map<String, List<Map<String, Object?>>> tables;

  int get totalRecords =>
      tables.values.fold<int>(0, (sum, rows) => sum + rows.length);
}

class BackupService {
  BackupService(this._dbHelper);

  final DatabaseHelper _dbHelper;

  static const int currentFormatVersion = 1;
  static const String appSignature = 'hackmatch_backup';

  static const Map<String, List<String>> _requiredFields = {
    AppConstants.tableStudents: [
      'id',
      'name',
      'email',
      'college',
      'year_of_study',
      'primary_role',
      'created_at',
    ],
    AppConstants.tableHackathons: [
      'id',
      'title',
      'organizer',
      'mode',
      'registration_deadline',
      'start_date',
      'end_date',
      'created_at',
    ],
    AppConstants.tableTeams: [
      'id',
      'hackathon_id',
      'name',
      'invite_code',
      'created_by',
      'created_at',
    ],
    AppConstants.tableTeamMembers: [
      'id',
      'team_id',
      'student_id',
      'role',
      'status',
      'created_at',
    ],
    AppConstants.tableTasks: [
      'id',
      'hackathon_id',
      'title',
      'created_at',
    ],
    AppConstants.tableSubmissionItems: [
      'id',
      'hackathon_id',
      'label',
      'updated_at',
    ],
    AppConstants.tablePastResults: [
      'id',
      'event_title',
      'project_title',
      'placement',
      'event_date',
      'created_at',
    ],
  };

  Future<String> exportToJson() async {
    final db = await _dbHelper.database;
    final data = <String, List<Map<String, Object?>>>{};
    for (final table in AppConstants.requiredTables) {
      final rows = await db.query(table);
      data[table] = rows.map((row) => Map<String, Object?>.from(row)).toList();
    }

    final payload = <String, Object?>{
      'signature': appSignature,
      'format_version': currentFormatVersion,
      'db_version': AppConstants.dbVersion,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'tables': data,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Validates JSON structure, version, required table presence, column types,
  /// and basic foreign-key consistency before touching the database.
  static ValidatedBackup parseAndValidate(String rawJson) {
    if (rawJson.trim().isEmpty) {
      throw const BackupValidationException('Backup file is empty.');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException catch (error) {
      throw BackupValidationException('Invalid JSON format: ${error.message}');
    }
    if (decoded is! Map) {
      throw const BackupValidationException('Backup root must be a JSON object.');
    }

    if (decoded['signature'] != appSignature) {
      throw const BackupValidationException(
        'Unrecognized backup file (missing HackMatch signature).',
      );
    }

    final formatVersion = decoded['format_version'];
    if (formatVersion is! int ||
        formatVersion < 1 ||
        formatVersion > currentFormatVersion) {
      throw BackupValidationException(
        'Incompatible backup format version: $formatVersion.',
      );
    }

    final exportedAt = decoded['exported_at'];
    if (exportedAt is! String || DateTime.tryParse(exportedAt) == null) {
      throw const BackupValidationException('Backup exported_at timestamp is invalid.');
    }

    final rawTables = decoded['tables'];
    if (rawTables is! Map) {
      throw const BackupValidationException('Backup is missing the tables object.');
    }

    final validated = <String, List<Map<String, Object?>>>{};
    for (final table in AppConstants.requiredTables) {
      if (!rawTables.containsKey(table)) {
        throw BackupValidationException('Backup is missing required table "$table".');
      }
      final rawRows = rawTables[table];
      if (rawRows is! List) {
        throw BackupValidationException('Table "$table" must be a JSON array.');
      }

      final rows = <Map<String, Object?>>[];
      final requiredCols = _requiredFields[table] ?? const [];
      for (var i = 0; i < rawRows.length; i++) {
        final rawRow = rawRows[i];
        if (rawRow is! Map) {
          throw BackupValidationException(
            'Row $i in table "$table" must be an object.',
          );
        }
        final row = <String, Object?>{};
        for (final entry in rawRow.entries) {
          if (entry.key is! String) {
            throw BackupValidationException(
              'Invalid column name in table "$table" row $i.',
            );
          }
          final v = entry.value;
          if (v != null && v is! String && v is! num && v is! bool) {
            throw BackupValidationException(
              'Unsupported value type for "$table.${entry.key}" in row $i.',
            );
          }
          row[entry.key as String] = v is bool ? (v ? 1 : 0) : v;
        }

        for (final col in requiredCols) {
          if (!row.containsKey(col) || row[col] == null) {
            throw BackupValidationException(
              'Missing required field "$col" in "$table" row $i.',
            );
          }
        }
        rows.add(row);
      }
      validated[table] = rows;
    }

    // Validate critical type constraints early
    for (final row in validated[AppConstants.tableStudents]!) {
      if (row['year_of_study'] is! int) {
        throw const BackupValidationException(
          'Student year_of_study must be an integer.',
        );
      }
    }

    // Cross-table FK sanity check before clearing live data
    final studentIds = {
      for (final row in validated[AppConstants.tableStudents]!)
        row['id'] as String,
    };
    final hackIds = {
      for (final row in validated[AppConstants.tableHackathons]!)
        row['id'] as String,
    };
    final teamIds = {
      for (final row in validated[AppConstants.tableTeams]!)
        row['id'] as String,
    };

    for (final row in validated[AppConstants.tableTeams]!) {
      if (!hackIds.contains(row['hackathon_id'])) {
        throw const BackupValidationException(
          'Backup team references a missing hackathon.',
        );
      }
      if (!studentIds.contains(row['created_by'])) {
        throw const BackupValidationException(
          'Backup team references a missing creator student.',
        );
      }
    }
    for (final row in validated[AppConstants.tableTeamMembers]!) {
      if (!teamIds.contains(row['team_id']) ||
          !studentIds.contains(row['student_id'])) {
        throw const BackupValidationException(
          'Backup team member references a missing team or student.',
        );
      }
    }

    return ValidatedBackup(
      formatVersion: formatVersion,
      exportedAt: exportedAt,
      tables: validated,
    );
  }

  /// Restores a validated backup atomically inside a single SQLite transaction.
  /// If any insert or constraint check fails, the entire transaction rolls back
  /// and the existing database stays untouched.
  Future<ValidatedBackup> restoreFromJson(String rawJson) async {
    final backup = parseAndValidate(rawJson);
    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      await txn.execute('PRAGMA defer_foreign_keys = ON');

      // Clear child tables before parents
      await txn.delete(AppConstants.tableSubmissionItems);
      await txn.delete(AppConstants.tableTasks);
      await txn.delete(AppConstants.tableTeamMembers);
      await txn.delete(AppConstants.tableTeams);
      await txn.delete(AppConstants.tablePastResults);
      await txn.delete(AppConstants.tableHackathons);
      await txn.delete(AppConstants.tableStudents);

      // Insert parents before children
      const insertOrder = [
        AppConstants.tableStudents,
        AppConstants.tableHackathons,
        AppConstants.tableTeams,
        AppConstants.tableTeamMembers,
        AppConstants.tableTasks,
        AppConstants.tableSubmissionItems,
        AppConstants.tablePastResults,
      ];

      for (final table in insertOrder) {
        final rows = backup.tables[table]!;
        for (final row in rows) {
          await txn.insert(
            table,
            row,
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        }
      }
    });

    return backup;
  }
}
