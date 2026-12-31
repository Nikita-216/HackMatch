import 'package:material_ui/material_ui.dart';

import '../models/team.dart';
import '../models/team_member.dart';
import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';
import 'team_form_sheet.dart';

enum _TeamsSection { myTeams, discover, invites }

class TeamsScreen extends StatefulWidget {
  const TeamsScreen({super.key});

  @override
  State<TeamsScreen> createState() => _TeamsScreenState();
}

class _TeamsScreenState extends State<TeamsScreen> {
  _TeamsSection _section = _TeamsSection.myTeams;
  String _inviteFilter = 'all';

  Future<void> _runAction(
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    try {
      await action();
      if (mounted && successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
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
    final pendingIncoming = store.pendingIncomingInvitationCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teams & Matching'),
        actions: [
          TextButton.icon(
            onPressed: () => AppRoutes.openSkillMatching(context),
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: const Text('Match'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'teams_create_team_fab',
        onPressed: () => TeamFormSheet.show(context),
        icon: const Icon(Icons.add),
        label: const Text('Create Team'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_TeamsSection>(
                segments: [
                  ButtonSegment(
                    value: _TeamsSection.myTeams,
                    label: Text('My Teams (${store.myTeams.length})'),
                  ),
                  const ButtonSegment(
                    value: _TeamsSection.discover,
                    label: Text('Discover'),
                  ),
                  ButtonSegment(
                    value: _TeamsSection.invites,
                    label: Text(
                      pendingIncoming > 0
                          ? 'Invites ($pendingIncoming)'
                          : 'Invites',
                    ),
                  ),
                ],
                selected: {_section},
                onSelectionChanged: (selection) =>
                    setState(() => _section = selection.first),
              ),
            ),
          ),
          Expanded(
            child: switch (_section) {
              _TeamsSection.myTeams => _buildMyTeams(context, store),
              _TeamsSection.discover => _buildDiscoverTeams(context, store),
              _TeamsSection.invites => _buildInvitations(context, store),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMyTeams(BuildContext context, HackMatchStore store) {
    final teams = store.myTeams;
    if (teams.isEmpty) {
      return EmptyState(
        icon: Icons.groups_outlined,
        title: 'No teams yet',
        message: 'Create a hackathon team or browse open teams to join.',
        actionLabel: 'Create Team',
        onAction: () => TeamFormSheet.show(context),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      itemCount: teams.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final team = teams[index];
        return _TeamSummaryCard(
          team: team,
          hackathonTitle: store.hackathonTitle(team.hackathonId),
          activeCount: store.memberCountForTeam(team.id, activeOnly: true),
          pendingCount: store
              .membersForTeam(team.id)
              .where((m) => m.isPending)
              .length,
          isLeader: store.isCurrentUserLeaderOf(team.id),
          onTap: () => AppRoutes.openTeamDetail(context, team.id),
        );
      },
    );
  }

  Widget _buildDiscoverTeams(BuildContext context, HackMatchStore store) {
    final teams = store.availableTeams;
    final me = store.currentUser;
    if (teams.isEmpty) {
      return const EmptyState(
        icon: Icons.search_off_outlined,
        title: 'No other teams right now',
        message: 'You are already part of all active teams in the directory.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      itemCount: teams.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final team = teams[index];
        final activeCount = store.memberCountForTeam(team.id, activeOnly: true);
        final isFull = activeCount >= team.maxMembers;
        final myRecord =
            me != null ? store.membershipFor(team.id, me.id) : null;
        final isInvited = myRecord != null && myRecord.status == 'invited';

        return _TeamSummaryCard(
          team: team,
          hackathonTitle: store.hackathonTitle(team.hackathonId),
          activeCount: activeCount,
          pendingCount: store
              .membersForTeam(team.id)
              .where((m) => m.isPending)
              .length,
          isLeader: false,
          onTap: () => AppRoutes.openTeamDetail(context, team.id),
          footerAction: isInvited
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => _runAction(
                        () => store.rejectTeamInvitation(myRecord.id),
                        successMessage: 'Declined invite from ${team.name}.',
                      ),
                      child: const Text('Reject'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: isFull
                          ? null
                          : () => _runAction(
                                () => store.acceptTeamInvitation(myRecord.id),
                                successMessage: 'Joined ${team.name}!',
                              ),
                      child: Text(isFull ? 'Full' : 'Accept Invite'),
                    ),
                  ],
                )
              : Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonalIcon(
                    onPressed: isFull
                        ? null
                        : () => _runAction(
                              () => store.joinTeam(team.id),
                              successMessage: 'Joined ${team.name}!',
                            ),
                    icon: Icon(isFull ? Icons.block : Icons.group_add_outlined, size: 18),
                    label: Text(isFull ? 'Team Full' : 'Join Team'),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildInvitations(BuildContext context, HackMatchStore store) {
    final incoming = store.incomingInvitations
        .where((m) => _matchesInviteFilter(m, _inviteFilter))
        .toList();
    final outgoing = store.outgoingInvitations
        .where((m) => _matchesInviteFilter(m, _inviteFilter))
        .toList();
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final entry in const [
                ('all', 'All'),
                ('pending', 'Pending'),
                ('accepted', 'Accepted'),
                ('rejected', 'Rejected'),
                ('cancelled', 'Cancelled'),
              ]) ...[
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: _inviteFilter == entry.$1,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _inviteFilter = entry.$1),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: incoming.isEmpty && outgoing.isEmpty
              ? const EmptyState(
                  icon: Icons.mail_outline,
                  title: 'No invitations here',
                  message: 'Invitations and join requests matching this filter will appear here.',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                  children: [
                    if (incoming.isNotEmpty) ...[
                      Text(
                        'Incoming (${incoming.length})',
                        style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      for (final inv in incoming)
                        _buildIncomingInviteCard(context, store, inv, colors),
                      const SizedBox(height: 14),
                    ],
                    if (outgoing.isNotEmpty) ...[
                      Text(
                        'Outgoing & Team Requests (${outgoing.length})',
                        style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      for (final inv in outgoing)
                        _buildOutgoingInviteCard(context, store, inv, colors),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildIncomingInviteCard(
    BuildContext context,
    HackMatchStore store,
    TeamMember inv,
    ColorScheme colors,
  ) {
    final team = store.teamById(inv.teamId);
    final sender = inv.invitedBy != null
        ? store.studentById(inv.invitedBy!)?.name
        : null;
    final isFull = team != null &&
        store.memberCountForTeam(team.id, activeOnly: true) >= team.maxMembers;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      team?.name ?? 'Team',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  StatusBadge(
                    label: inv.invitationStatusLabel,
                    color: _inviteColor(inv.status, colors),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${sender != null ? 'Invited by $sender • ' : ''}Role: ${inv.role}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
              if (inv.status == 'invited') ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => _runAction(
                        () => store.rejectTeamInvitation(inv.id),
                        successMessage: 'Invitation rejected.',
                      ),
                      child: const Text('Reject'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: isFull
                          ? null
                          : () => _runAction(
                                () => store.acceptTeamInvitation(inv.id),
                                successMessage:
                                    'Accepted invite to ${team?.name ?? 'team'}!',
                              ),
                      child: Text(isFull ? 'Team Full' : 'Accept'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOutgoingInviteCard(
    BuildContext context,
    HackMatchStore store,
    TeamMember inv,
    ColorScheme colors,
  ) {
    final team = store.teamById(inv.teamId);
    final studentName = store.studentById(inv.studentId)?.name ?? 'Student';
    final isFull = team != null &&
        store.memberCountForTeam(team.id, activeOnly: true) >= team.maxMembers;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$studentName → ${team?.name ?? 'Team'}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  StatusBadge(
                    label: inv.invitationStatusLabel,
                    color: _inviteColor(inv.status, colors),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                inv.status == 'requested'
                    ? 'Join request • ${inv.role}'
                    : 'Invited role • ${inv.role}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
              if (inv.status == 'invited') ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    onPressed: () => _runAction(
                      () => store.cancelTeamInvitation(inv.id),
                      successMessage: 'Cancelled invitation for $studentName.',
                    ),
                    child: const Text('Cancel Invite'),
                  ),
                ),
              ] else if (inv.status == 'requested') ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => _runAction(
                        () => store.rejectTeamInvitation(inv.id),
                        successMessage: 'Declined join request.',
                      ),
                      child: const Text('Decline'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: isFull
                          ? null
                          : () => _runAction(
                                () => store.acceptTeamInvitation(inv.id),
                                successMessage:
                                    '$studentName joined ${team?.name ?? 'team'}!',
                              ),
                      child: Text(isFull ? 'Full' : 'Approve'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool _matchesInviteFilter(TeamMember member, String filter) {
    switch (filter) {
      case 'pending':
        return member.isPending;
      case 'accepted':
        return member.status == 'member';
      case 'rejected':
        return member.status == 'rejected';
      case 'cancelled':
        return member.status == 'cancelled';
      default:
        return true;
    }
  }

  Color _inviteColor(String status, ColorScheme colors) {
    switch (status) {
      case 'member':
        return Colors.green.shade700;
      case 'invited':
      case 'requested':
        return Colors.orange.shade800;
      case 'rejected':
        return Colors.red.shade700;
      default:
        return colors.outline;
    }
  }
}

class _TeamSummaryCard extends StatelessWidget {
  const _TeamSummaryCard({
    required this.team,
    required this.hackathonTitle,
    required this.activeCount,
    required this.pendingCount,
    required this.isLeader,
    required this.onTap,
    this.footerAction,
  });

  final Team team;
  final String hackathonTitle;
  final int activeCount;
  final int pendingCount;
  final bool isLeader;
  final VoidCallback onTap;
  final Widget? footerAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isFull = activeCount >= team.maxMembers;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      team.name,
                      style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (isLeader) ...[
                    StatusBadge(label: 'Leader', color: colors.primary),
                    const SizedBox(width: 6),
                  ],
                  StatusBadge(
                    label: team.inviteCode,
                    color: colors.primary,
                    icon: Icons.key_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                hackathonTitle,
                style: textTheme.bodySmall?.copyWith(color: colors.secondary),
              ),
              if (team.ideaSummary.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  team.ideaSummary,
                  style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: (activeCount / team.maxMembers).clamp(0.0, 1.0),
                minHeight: 6,
                borderRadius: BorderRadius.circular(999),
                color: isFull ? Colors.orange.shade800 : colors.secondary,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusBadge(
                    label: '$activeCount/${team.maxMembers} members',
                    color: isFull ? Colors.orange.shade800 : colors.secondary,
                  ),
                  if (pendingCount > 0)
                    StatusBadge(
                      label: '$pendingCount pending',
                      color: Colors.orange.shade700,
                    ),
                  if (team.targetTrack.isNotEmpty)
                    StatusBadge(label: team.targetTrack, color: colors.primary),
                ],
              ),
              if (footerAction != null) ...[
                const SizedBox(height: 10),
                footerAction!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
