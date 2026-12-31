import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../models/student.dart';
import '../providers/hackmatch_store.dart';
import '../utils/formatters.dart';

class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({super.key, required this.student});

  final Student student;

  static Future<bool?> show(BuildContext context, {required Student student}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => EditProfileSheet(student: student),
    );
  }

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _collegeController;
  late final TextEditingController _bioController;
  late final TextEditingController _githubController;
  late final TextEditingController _interestsController;

  late int _yearOfStudy;
  late String _primaryRole;
  late String _availability;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    _nameController = TextEditingController(text: s.name);
    _emailController = TextEditingController(text: s.email);
    _collegeController = TextEditingController(text: s.college);
    _bioController = TextEditingController(text: s.bio);
    _githubController = TextEditingController(text: s.githubUrl);
    _interestsController = TextEditingController(text: s.interests.join(', '));
    _yearOfStudy = s.yearOfStudy;
    _primaryRole = s.primaryRole;
    _availability = s.availability;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _collegeController.dispose();
    _bioController.dispose();
    _githubController.dispose();
    _interestsController.dispose();
    super.dispose();
  }

  String? _validateGithub(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return 'Use a valid URL (https://github.com/username)';
    }
    return null;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final interests = _interestsController.text
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();

    final updated = widget.student.copyWith(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      college: _collegeController.text.trim(),
      yearOfStudy: _yearOfStudy,
      primaryRole: _primaryRole,
      availability: _availability,
      bio: _bioController.text.trim(),
      githubUrl: _githubController.text.trim(),
      interests: interests,
    );

    final store = HackMatchScope.of(context);
    try {
      await store.updateCurrentStudent(updated);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update profile: $error')),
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
                'Edit Student Profile',
                style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Full name *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter your name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty || !trimmed.contains('@')) {
                    return 'Enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _collegeController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'College / University *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter your college' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: AppConstants.roles.contains(_primaryRole)
                          ? _primaryRole
                          : AppConstants.roles.first,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Primary role',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final role in AppConstants.roles)
                          DropdownMenuItem(value: role, child: Text(role)),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _primaryRole = value);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _yearOfStudy.clamp(1, 6),
                      decoration: const InputDecoration(
                        labelText: 'Year',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (var y = 1; y <= 6; y++)
                          DropdownMenuItem(value: y, child: Text('Year $y')),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _yearOfStudy = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Availability',
                style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final status in AppConstants.availabilityStatuses)
                    ChoiceChip(
                      label: Text(Formatters.availabilityLabel(status)),
                      selected: _availability == status,
                      onSelected: (_) => setState(() => _availability = status),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _githubController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'GitHub profile URL',
                  hintText: 'https://github.com/username',
                  prefixIcon: Icon(Icons.code),
                  border: OutlineInputBorder(),
                ),
                validator: _validateGithub,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _interestsController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Interests (comma-separated)',
                  hintText: 'EdTech, Applied AI, Accessibility',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bioController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Bio',
                  hintText: 'Share what you love building at hackathons...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save Profile'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
