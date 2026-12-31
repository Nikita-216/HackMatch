import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/match_card.dart';

class SkillMatchingScreen extends StatefulWidget {
  const SkillMatchingScreen({super.key});

  @override
  State<SkillMatchingScreen> createState() => _SkillMatchingScreenState();
}

class _SkillMatchingScreenState extends State<SkillMatchingScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _selectedRole;
  String? _selectedAvailability;
  String? _selectedSkill;
  int _minScore = 0;

  bool get _hasFilters =>
      _query.trim().isNotEmpty ||
      _selectedRole != null ||
      _selectedAvailability != null ||
      _selectedSkill != null ||
      _minScore > 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _query = '';
      _selectedRole = null;
      _selectedAvailability = null;
      _selectedSkill = null;
      _minScore = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final peerSkills = store.availablePeerSkills;
    final matches = store.filterMatches(
      query: _query,
      role: _selectedRole,
      availability: _selectedAvailability,
      skill: _selectedSkill,
      minScore: _minScore,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Skill Matching'),
        actions: [
          if (_hasFilters)
            TextButton(onPressed: _clearFilters, child: const Text('Clear')),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Search teammate, role, skill, or interest...',
              elevation: const WidgetStatePropertyAll(0),
              backgroundColor: WidgetStatePropertyAll(
                colors.surfaceContainerHighest.withValues(alpha: 0.55),
              ),
              leading: const Icon(Icons.search),
              trailing: [
                if (_query.isNotEmpty)
                  IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    icon: const Icon(Icons.close),
                  ),
              ],
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final score in const [50, 70]) ...[
                  FilterChip(
                    label: Text('$score%+ match'),
                    selected: _minScore == score,
                    onSelected: (selected) =>
                        setState(() => _minScore = selected ? score : 0),
                  ),
                  const SizedBox(width: 8),
                ],
                for (final status in const ['available', 'open_to_invites']) ...[
                  FilterChip(
                    label: Text(Formatters.availabilityLabel(status)),
                    selected: _selectedAvailability == status,
                    onSelected: (selected) => setState(
                      () => _selectedAvailability = selected ? status : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                for (final role in AppConstants.roles) ...[
                  FilterChip(
                    label: Text(role),
                    selected: _selectedRole == role,
                    onSelected: (selected) =>
                        setState(() => _selectedRole = selected ? role : null),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          if (peerSkills.isNotEmpty) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final skill in peerSkills) ...[
                    ChoiceChip(
                      label: Text(skill),
                      selected: _selectedSkill == skill,
                      visualDensity: VisualDensity.compact,
                      onSelected: (selected) => setState(
                        () => _selectedSkill = selected ? skill : null,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Text(
                  '${matches.length} recommended ${matches.length == 1 ? 'teammate' : 'teammates'}',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  'Ranked by skill fit',
                  style: textTheme.labelSmall?.copyWith(color: colors.secondary),
                ),
              ],
            ),
          ),
          Expanded(
            child: matches.isEmpty
                ? EmptyState(
                    icon: Icons.person_search_outlined,
                    title: 'No matching teammates',
                    message: _hasFilters
                        ? 'Try widening your filters or clearing the search query.'
                        : 'Add more peers to see complementary teammate recommendations.',
                    actionLabel: _hasFilters ? 'Clear filters' : null,
                    onAction: _hasFilters ? _clearFilters : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: matches.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final match = matches[index];
                      return MatchCard(
                        match: match,
                        onTap: () =>
                            AppRoutes.openStudentProfile(context, match.student.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
