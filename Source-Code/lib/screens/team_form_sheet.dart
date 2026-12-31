import 'package:material_ui/material_ui.dart';

import '../models/team.dart';
import '../providers/hackmatch_store.dart';

class TeamFormSheet extends StatefulWidget {
  const TeamFormSheet({super.key, this.existing});

  final Team? existing;

  static Future<bool?> show(BuildContext context, {Team? existing}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => TeamFormSheet(existing: existing),
    );
  }

  @override
  State<TeamFormSheet> createState() => _TeamFormSheetState();
}

class _TeamFormSheetState extends State<TeamFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _trackController;
  late final TextEditingController _ideaController;

  String? _hackathonId;
  late int _maxMembers;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _trackController = TextEditingController(text: e?.targetTrack ?? '');
    _ideaController = TextEditingController(text: e?.ideaSummary ?? '');
    _hackathonId = e?.hackathonId;
    _maxMembers = (e?.maxMembers ?? 4).clamp(2, 8);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _trackController.dispose();
    _ideaController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final store = HackMatchScope.of(context);
    final selectedHackathonId = _hackathonId ??
        (store.hackathons.isNotEmpty ? store.hackathons.first.id : null);
    if (selectedHackathonId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a hackathon before creating a team.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final existing = widget.existing;
      if (existing != null) {
        await store.updateTeamDetails(
          existing.copyWith(
            hackathonId: selectedHackathonId,
            name: _nameController.text.trim(),
            targetTrack: _trackController.text.trim(),
            ideaSummary: _ideaController.text.trim(),
            maxMembers: _maxMembers,
          ),
        );
      } else {
        await store.createTeam(
          hackathonId: selectedHackathonId,
          name: _nameController.text.trim(),
          targetTrack: _trackController.text.trim(),
          ideaSummary: _ideaController.text.trim(),
          maxMembers: _maxMembers,
        );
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

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hackathons = store.hackathons;
    final effectiveHackId = _hackathonId != null &&
            hackathons.any((h) => h.id == _hackathonId)
        ? _hackathonId
        : (hackathons.isNotEmpty ? hackathons.first.id : null);
    final currentMembers = widget.existing != null
        ? store.memberCountForTeam(widget.existing!.id)
        : 1;
    final minCapacity = currentMembers < 2 ? 2 : currentMembers;
    if (_maxMembers < minCapacity) _maxMembers = minCapacity;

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
                _isEditing ? 'Edit Team' : 'Create Team',
                style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Team name *',
                  hintText: 'e.g. CodeCrafters',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter a team name' : null,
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
                  onChanged: (value) => setState(() => _hackathonId = value),
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _trackController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Target track',
                  hintText: 'e.g. Smart Campus, Applied AI',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ideaController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Team description / idea',
                  hintText: 'What are you building together?',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    'Team capacity',
                    style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$_maxMembers members',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              Slider(
                value: _maxMembers.toDouble(),
                min: 2,
                max: 8,
                divisions: 6,
                label: '$_maxMembers',
                onChanged: (value) {
                  final next = value.round();
                  if (next < minCapacity) return;
                  setState(() => _maxMembers = next);
                },
              ),
              if (_isEditing && currentMembers > 2)
                Text(
                  'Minimum capacity is $currentMembers (current active members).',
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_isEditing ? 'Save Team' : 'Create Team'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
