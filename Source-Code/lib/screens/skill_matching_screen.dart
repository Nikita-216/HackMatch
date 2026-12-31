import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../models/team.dart';
import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/match_card.dart';

class SkillMatchingScreen extends StatefulWidget {
  const SkillMatchingScreen({super.key, this.teamId});

  final String? teamId;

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

  Future<void> _invite(
    HackMatchStore store,
    Team team,
    String studentId,
    String studentName,
  ) async {
    try {
      await store.inviteStudentToTeam(teamId: team.id, studentId: studentId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invitation sent to $studentName.')),
        );
      }
    } catch (error) {
      if (mounted) {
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
    final team = widget.teamId != null ? store.teamById(widget.teamId!) : null;
    final isLeaderForTeam = team != null && store.isCurrentUserLeaderOf(team.id);
    final teamIsFull = team != null &&
        store.memberCountForTeam(team.id, activeOnly: true) >= team.maxMembers;

    final baseMatches = team != null
        ? store.recommendedTeammatesForTeam(team.id)
        : store.matchedStudents;
    final q = _query.trim().toLowerCase();
    final matches = baseMatches.where((match) {
      final s = match.student;
      if (match.score < _minScore) return false;
      if (_selectedRole != null &&
          _selectedRole!.isNotEmpty &&
          s.primaryRole != _selectedRole) {
        return false;
      }
      if (_selectedAvailability != null &&
          _selectedAvailability!.isNotEmpty &&
          s.availability != _selectedAvailability) {
        return false;
      }
      if (_selectedSkill != null &&
          _selectedSkill!.isNotEmpty &&
          !s.skills.any(
            (sk) => sk.name.toLowerCase() == _selectedSkill!.toLowerCase(),
          )) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          s.name,
          s.college,
          s.primaryRole,
          s.bio,
          ...s.interests,
          ...s.skills.map((sk) => sk.name),
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    final peerSkills = store.availablePeerSkills;

    return Scaffold(
      appBar: AppBar(
        title: Text(team != null ? 'Invite to ${team.name}' : 'Skill Matching'),
        actions: [
          if (_hasFilters)
            TextButton(onPressed: _clearFilters, child: const Text('Clear')),
        ],
      ),
      body: Column(
        children: [
          if (team != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Row(
                children: [
                  Icon(Icons.groups_outlined, size: 16, color: colors.secondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      teamIsFull
                          ? 'Team is full (${team.maxMembers}/${team.maxMembers}). Increase capacity to invite more.'
                          : '${store.memberCountForTeam(team.id)}/${team.maxMembers} members • Tap Invite to send a team invitation',
                      style: textTheme.labelSmall?.copyWith(
                        color: teamIsFull ? Colors.orange.shade800 : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
                      String? actionLabel;
                      VoidCallback? onAction;
                      bool actionEnabled = false;

                      if (isLeaderForTeam) {
                        final record = store.membershipFor(team.id, match.student.id);
                        if (record != null && record.isPending) {
                          actionLabel = 'Pending';
                          actionEnabled = false;
                        } else if (teamIsFull) {
                          actionLabel = 'Team Full';
                          actionEnabled = false;
                        } else {
                          actionLabel =
                              record != null && (record.status == 'rejected' || record.status == 'cancelled')
                                  ? 'Re-invite'
                                  : 'Invite';
                          actionEnabled = true;
                          onAction = () => _invite(
                                store,
                                team,
                                match.student.id,
                                match.student.name,
                              );
                        }
                      }

                      return MatchCard(
                        match: match,
                        actionLabel: actionLabel,
                        actionEnabled: actionEnabled,
                        onAction: onAction,
                        onTap: () => AppRoutes.openStudentProfile(
                          context,
                          match.student.id,
                          inviteTeamId: isLeaderForTeam ? team.id : null,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
