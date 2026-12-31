import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../models/student.dart';
import '../providers/hackmatch_store.dart';

class SkillFormSheet extends StatefulWidget {
  const SkillFormSheet({super.key, this.existing});

  final StudentSkill? existing;

  static Future<bool?> show(BuildContext context, {StudentSkill? existing}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SkillFormSheet(existing: existing),
    );
  }

  @override
  State<SkillFormSheet> createState() => _SkillFormSheetState();
}

class _SkillFormSheetState extends State<SkillFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _category;
  late int _proficiency;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _category = (e != null && AppConstants.skillCategories.contains(e.category))
        ? e.category
        : AppConstants.skillCategories.first;
    _proficiency = (e?.proficiency ?? 3).clamp(1, 5);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final store = HackMatchScope.of(context);
    final skill = StudentSkill(
      name: _nameController.text.trim(),
      category: _category,
      proficiency: _proficiency,
    );

    try {
      await store.upsertCurrentUserSkill(
        skill,
        replacingName: widget.existing?.name,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save skill: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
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
                _isEditing ? 'Edit Technical Skill' : 'Add Technical Skill',
                style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Skill name *',
                  hintText: 'e.g. Python, Figma, Docker',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a skill name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Text(
                'Category',
                style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final category in AppConstants.skillCategories)
                    ChoiceChip(
                      label: Text(category),
                      selected: _category == category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    'Proficiency',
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
                      '$_proficiency/5 • ${StudentSkill.proficiencyLabel(_proficiency)}',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              Slider(
                value: _proficiency.toDouble(),
                min: 1,
                max: 5,
                divisions: 4,
                label: '$_proficiency/5',
                onChanged: (value) => setState(() => _proficiency = value.round()),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.check),
                  label: Text(_isEditing ? 'Update Skill' : 'Save Skill'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
