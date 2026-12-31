import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import '../providers/hackmatch_store.dart';
import '../services/backup_service.dart';
import '../utils/formatters.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _busy = false;
  String? _statusMessage;
  bool _statusIsError = false;

  void _setStatus(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _statusMessage = message;
      _statusIsError = isError;
    });
  }

  Future<void> _exportBackupFile(HackMatchStore store) async {
    setState(() => _busy = true);
    try {
      final json = await store.exportBackupJson();
      final bytes = Uint8List.fromList(utf8.encode(json));
      final stamp = Formatters.toIsoDate(DateTime.now());
      final fileName = 'hackmatch-backup-$stamp.json';

      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Save HackMatch Backup',
        fileName: fileName,
        bytes: bytes,
        mimeType: 'application/json',
      );

      if (savedUri != null) {
        _setStatus('Backup exported successfully to $fileName.');
      } else {
        // Fallback info if user cancelled the picker.
        _setStatus('Export cancelled.');
      }
    } catch (error) {
      try {
        final json = await store.exportBackupJson();
        final dir = await getApplicationDocumentsDirectory();
        final file = File(p.join(dir.path, 'hackmatch-backup-latest.json'));
        await file.writeAsString(json);
        _setStatus('Backup saved locally to ${file.path}.');
      } catch (inner) {
        _setStatus('Export failed: $inner', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyBackupJson(HackMatchStore store) async {
    setState(() => _busy = true);
    try {
      final json = await store.exportBackupJson();
      await Clipboard.setData(ClipboardData(text: json));
      _setStatus('Backup JSON copied to clipboard.');
    } catch (error) {
      _setStatus('Could not copy backup: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickAndRestoreFile(HackMatchStore store) async {
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Select HackMatch JSON Backup',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (picked == null) {
        _setStatus('Restore cancelled.');
        return;
      }

      final String rawJson;
      final bytes = await picked.readAsBytes();
      rawJson = utf8.decode(bytes);
      await _validateConfirmAndRestore(store, rawJson);
    } catch (error) {
      _setStatus('Could not read backup file: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pasteAndRestore(HackMatchStore store) async {
    final controller = TextEditingController();
    final submitted = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore from JSON'),
        content: TextField(
          controller: controller,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Paste HackMatch backup JSON here...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Validate'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (submitted == null || submitted.trim().isEmpty || !mounted) return;

    setState(() => _busy = true);
    try {
      await _validateConfirmAndRestore(store, submitted);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _validateConfirmAndRestore(
    HackMatchStore store,
    String rawJson,
  ) async {
    final ValidatedBackup preview;
    try {
      preview = BackupService.parseAndValidate(rawJson);
    } catch (error) {
      _setStatus('Invalid backup: $error', isError: true);
      return;
    }

    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Replace existing data?'),
        content: Text(
          'This backup (v${preview.formatVersion}, exported ${Formatters.fullDate(preview.exportedAt)}) contains ${preview.totalRecords} records across all 7 tables.\n\nRestoring will replace your current local data inside a safe transaction.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      _setStatus('Restore cancelled.');
      return;
    }

    try {
      await store.restoreBackupJson(rawJson);
      _setStatus(
        'Restored ${preview.totalRecords} records safely across all 7 tables.',
      );
    } catch (error) {
      _setStatus(
        'Restore failed and rolled back cleanly: $error',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final counts = <String, int>{
      AppConstants.tableStudents: store.students.length,
      AppConstants.tableHackathons: store.hackathons.length,
      AppConstants.tableTeams: store.teams.length,
      AppConstants.tableTeamMembers: store.teamMembers.length,
      AppConstants.tableTasks: store.tasks.length,
      AppConstants.tableSubmissionItems: store.submissionItems.length,
      AppConstants.tablePastResults: store.pastResults.length,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          if (_statusMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _statusIsError
                    ? colors.errorContainer
                    : colors.secondaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    _statusIsError
                        ? Icons.error_outline
                        : Icons.check_circle_outline,
                    color: _statusIsError
                        ? colors.onErrorContainer
                        : colors.onSecondaryContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _statusMessage!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: _statusIsError
                            ? colors.onErrorContainer
                            : colors.onSecondaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Local Snapshot (7 Tables)',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final entry in counts.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Text(
                            entry.key,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${entry.value}',
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Export Backup',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Exports all seven SQLite tables as versioned JSON (format v${BackupService.currentFormatVersion}) with IDs, relationships, and timestamps.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : () => _exportBackupFile(store),
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('Export JSON File'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _copyBackupJson(store),
                      icon: const Icon(Icons.copy_outlined),
                      label: const Text('Copy Backup JSON'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Restore Backup',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Validates schema, required fields, types, and foreign keys before restoring inside a single atomic transaction.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed:
                          _busy ? null : () => _pickAndRestoreFile(store),
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Pick JSON Backup File'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _pasteAndRestore(store),
                      icon: const Icon(Icons.paste_outlined),
                      label: const Text('Paste Backup JSON'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_busy) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}
