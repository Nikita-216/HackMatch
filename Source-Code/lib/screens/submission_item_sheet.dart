import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../models/submission_item.dart';
import '../providers/hackmatch_store.dart';
import '../utils/formatters.dart';

class SubmissionItemSheet extends StatefulWidget {
  const SubmissionItemSheet({super.key, this.existing});

  final SubmissionItem? existing;

  static Future<bool?> show(
    BuildContext context, {
    SubmissionItem? existing,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SubmissionItemSheet(existing: existing),
    );
  }

  @override
  State<SubmissionItemSheet> createState() => _SubmissionItemSheetState();
}

class _SubmissionItemSheetState extends State<SubmissionItemSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController;
  late final TextEditingController _urlController;
  late final TextEditingController _notesController;

  String? _hackathonId;
  String? _teamId;
  late String _itemType;
  late bool _isRequired;
  late bool _isCompleted;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _labelController = TextEditingController(text: e?.label ?? '');
    _urlController = TextEditingController(text: e?.urlOrValue ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _hackathonId = e?.hackathonId;
    _teamId = e?.teamId;
    _itemType = e?.itemType ?? 'repo';
    _isRequired = e?.isRequired ?? true;
    _isCompleted = e?.isCompleted ?? false;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _urlController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  bool get _expectsUrl =>
      _itemType == 'repo' ||
      _itemType == 'demo_video' ||
      _itemType == 'link' ||
      _itemType == 'deployment';

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final store = HackMatchScope.of(context);
    final selectedHackId = _hackathonId ??
        (store.hackathons.isNotEmpty ? store.hackathons.first.id : null);
    if (selectedHackId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a hackathon first.')),
      );
      return;
    }

    setState(() => _saving = true);
    final existing = widget.existing;
    final item = SubmissionItem(
      id: existing?.id ?? 'sub_${DateTime.now().microsecondsSinceEpoch}',
      hackathonId: selectedHackId,
      teamId: _teamId,
      label: _labelController.text.trim(),
      itemType: _itemType,
      urlOrValue: _urlController.text.trim(),
      isRequired: _isRequired,
      isCompleted: _isCompleted,
      notes: _notesController.text.trim(),
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );

    try {
      if (_isEditing) {
        await store.updateSubmissionItem(item);
      } else {
        await store.addSubmissionItem(item);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$error'.replaceFirst('Bad state: ', ''))),
        );
      }
    }
  }

  String _typeLabel(String type) => switch (type) {
        'repo' => 'GitHub Repo',
        'demo_video' => 'Demo Video',
        'deck' => 'Pitch Deck',
        'document' => 'Document',
        'deployment' => 'Deployment',
        _ => 'Link',
      };

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final hackathons = store.hackathons;
    final effectiveHackId = _hackathonId != null &&
            hackathons.any((h) => h.id == _hackathonId)
        ? _hackathonId
        : (hackathons.isNotEmpty ? hackathons.first.id : null);
    final teamsForHack = effectiveHackId != null
        ? store.teamsForHackathon(effectiveHackId)
        : const [];
    final effectiveTeamId = _teamId != null &&
            teamsForHack.any((t) => t.id == _teamId)
        ? _teamId
        : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 16),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isEditing ? 'Edit Deliverable' : 'Add Deliverable',
                style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _labelController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Deliverable label *',
                  hintText: 'e.g. GitHub repository URL',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a deliverable label'
                    : null,
              ),
              const SizedBox(height: 12),
              Text(
                'Type',
                style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final type in AppConstants.submissionItemTypes)
                    ChoiceChip(
                      label: Text(_typeLabel(type)),
                      selected: _itemType == type,
                      onSelected: (_) => setState(() => _itemType = type),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (hackathons.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: effectiveHackId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Hackathon *',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final h in hackathons)
                      DropdownMenuItem(
                        value: h.id,
                        child: Text(h.title, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _hackathonId = value;
                      _teamId = null;
                    });
                  },
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                key: ValueKey('sub_team_$effectiveHackId'),
                initialValue: effectiveTeamId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Team (optional)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('No specific team'),
                  ),
                  for (final t in teamsForHack)
                    DropdownMenuItem<String?>(
                      value: t.id,
                      child: Text(t.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => setState(() => _teamId = value),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: _expectsUrl ? 'URL (GitHub / Demo / Link)' : 'Link or reference',
                  hintText: 'https://...',
                  prefixIcon: const Icon(Icons.link),
                  border: const OutlineInputBorder(),
                ),
                validator: _expectsUrl ? Formatters.validateOptionalUrl : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Required deliverable'),
                value: _isRequired,
                onChanged: (value) => setState(() => _isRequired = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Completed / ready to submit'),
                value: _isCompleted,
                onChanged: (value) => setState(() => _isCompleted = value),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_isEditing ? 'Update Deliverable' : 'Save Deliverable'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
