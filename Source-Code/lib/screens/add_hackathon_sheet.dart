import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../models/hackathon.dart';
import '../providers/hackmatch_store.dart';
import '../utils/formatters.dart';

class AddHackathonSheet extends StatefulWidget {
  const AddHackathonSheet({super.key, this.existing});

  final Hackathon? existing;

  static Future<Hackathon?> show(BuildContext context, {Hackathon? existing}) {
    return showModalBottomSheet<Hackathon>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => AddHackathonSheet(existing: existing),
    );
  }

  @override
  State<AddHackathonSheet> createState() => _AddHackathonSheetState();
}

class _AddHackathonSheetState extends State<AddHackathonSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _organizerController;
  late final TextEditingController _locationController;
  late final TextEditingController _prizeController;
  late final TextEditingController _tracksController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _rulesController;

  late String _mode;
  late String _registrationStatus;
  late DateTime _deadline;
  late DateTime _startDate;
  late DateTime _endDate;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final now = DateTime.now();
    _titleController = TextEditingController(text: e?.title ?? '');
    _organizerController = TextEditingController(text: e?.organizer ?? '');
    _locationController = TextEditingController(text: e?.location ?? 'Online');
    _prizeController = TextEditingController(text: e?.prizePool ?? '');
    _tracksController = TextEditingController(text: e?.tracks.join(', ') ?? '');
    _descriptionController = TextEditingController(text: e?.description ?? '');
    _rulesController = TextEditingController(text: e?.rules ?? '');
    _mode = e?.mode ?? 'online';
    _registrationStatus = e?.registrationStatus ?? 'interested';
    _deadline = _parseDate(e?.registrationDeadline) ?? now.add(const Duration(days: 14));
    _startDate = _parseDate(e?.startDate) ?? now.add(const Duration(days: 20));
    _endDate = _parseDate(e?.endDate) ?? now.add(const Duration(days: 22));
  }

  DateTime? _parseDate(String? raw) => raw == null ? null : DateTime.tryParse(raw);

  String _toIsoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _organizerController.dispose();
    _locationController.dispose();
    _prizeController.dispose();
    _tracksController.dispose();
    _descriptionController.dispose();
    _rulesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime current,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2025),
      lastDate: DateTime(2032),
    );
    if (picked != null && mounted) {
      setState(() => onSelected(picked));
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_endDate.isBefore(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date cannot be earlier than start date.')),
      );
      return;
    }

    setState(() => _saving = true);
    final tracks = _tracksController.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    final location = _locationController.text.trim().isEmpty
        ? (_mode == 'online' ? 'Online' : 'TBD')
        : _locationController.text.trim();

    final existing = widget.existing;
    final hackathon = Hackathon(
      id: existing?.id ?? 'hack_${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      organizer: _organizerController.text.trim(),
      mode: _mode,
      location: location,
      registrationDeadline: _toIsoDate(_deadline),
      startDate: _toIsoDate(_startDate),
      endDate: _toIsoDate(_endDate),
      prizePool: _prizeController.text.trim(),
      tracks: tracks,
      description: _descriptionController.text.trim(),
      rules: _rulesController.text.trim(),
      registrationStatus: _registrationStatus,
      isBookmarked: existing?.isBookmarked ?? false,
      userNotes: existing?.userNotes ?? '',
      isCustom: existing?.isCustom ?? true,
      createdAt: existing?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
    );

    final store = HackMatchScope.of(context);
    try {
      if (_isEditing) {
        await store.updateHackathon(hackathon);
      } else {
        await store.addHackathon(hackathon);
      }
      if (mounted) Navigator.of(context).pop(hackathon);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save hackathon: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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
                _isEditing ? 'Edit Hackathon' : 'Add Custom Hackathon',
                style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Event title *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter a title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _organizerController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Organizer *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter an organizer' : null,
              ),
              const SizedBox(height: 12),
              Text('Mode', style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final mode in AppConstants.hackathonModes)
                    ChoiceChip(
                      label: Text(Formatters.modeLabel(mode)),
                      selected: _mode == mode,
                      onSelected: (_) {
                        setState(() {
                          _mode = mode;
                          if (mode == 'online' && _locationController.text.trim().isEmpty) {
                            _locationController.text = 'Online';
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _locationController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _prizeController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Prize pool',
                        hintText: 'e.g. ₹50,000',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _DateFieldTile(
                      label: 'Deadline',
                      value: Formatters.shortDate(_toIsoDate(_deadline)),
                      onTap: () => _pickDate(
                        current: _deadline,
                        onSelected: (date) => _deadline = date,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DateFieldTile(
                      label: 'Start',
                      value: Formatters.shortDate(_toIsoDate(_startDate)),
                      onTap: () => _pickDate(
                        current: _startDate,
                        onSelected: (date) => _startDate = date,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DateFieldTile(
                      label: 'End',
                      value: Formatters.shortDate(_toIsoDate(_endDate)),
                      onTap: () => _pickDate(
                        current: _endDate,
                        onSelected: (date) => _endDate = date,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('Status', style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final status in AppConstants.registrationStatuses)
                    ChoiceChip(
                      label: Text(Formatters.registrationLabel(status)),
                      selected: _registrationStatus == status,
                      onSelected: (_) => setState(() => _registrationStatus = status),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tracksController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Tracks (comma-separated)',
                  hintText: 'AI/ML, EdTech, Sustainability',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _rulesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Rules & eligibility',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_isEditing ? 'Save Changes' : 'Save Hackathon'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateFieldTile extends StatelessWidget {
  const _DateFieldTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
