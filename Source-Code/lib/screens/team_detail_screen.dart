import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../models/team.dart';
import '../models/team_member.dart';
import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../widgets/match_card.dart';
import '../widgets/status_badge.dart';
import 'team_form_sheet.dart';

class TeamDetailScreen extends StatelessWidget {
  const TeamDetailScreen({super.key, required this.teamId});

  final String teamId;

  Future<void> _runGuarded(
    BuildContext context,
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    try {
      await action();
      if (context.mounted && successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$error'.replaceFirst('Bad state: ', ''))),
        );
      }
    }
  }

  Future<void> _editMemberRole(
    BuildContext context,
    HackMatchStore store,
    TeamMember member,
    String memberName,
  ) async {
    var selectedRole = AppConstants.roles.contains(member.role)
        ? member.role
        : AppConstants.roles.first;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Update role for $memberName'),
          content: DropdownButtonFormField<String>(
            initialValue: selectedRole,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Team role',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final role in AppConstants.roles)
                DropdownMenuItem(value: role, child: Text(role)),
            ],
            onChanged: (value) {
              if (value != null) setDialogState(() => selectedRole = value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && context.mounted) {
      await _runGuarded(
        context,
        () => store.updateTeamMemberRole(member.id, selectedRole),
        successMessage: 'Updated $memberName\'s role to $selectedRole.',
      );
    }
  }

  Future<void> _confirmTransferLeadership(
    BuildContext context,
    HackMatchStore store,
    Team team,
    String newLeaderId,
    String newLeaderName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Transfer leadership?'),
        content: Text(
          'Make $newLeaderName the leader of "${team.name}"? They will manage invitations, roles, and members.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Transfer'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _runGuarded(
        context,
        () => store.transferTeamLeadership(
          teamId: team.id,
          newLeaderId: newLeaderId,
        ),
        successMessage: '$newLeaderName is now the team leader.',
      );
    }
  }

  Future<void> _confirmRemoveMember(
    BuildContext context,
    HackMatchStore store,
    Team team,
    String studentId,
    String memberName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove member?'),
        content: Text('Remove $memberName from "${team.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _runGuarded(
        context,
        () => store.removeTeamMember(teamId: team.id, studentId: studentId),
        successMessage: 'Removed $memberName from ${team.name}.',
      );
    }
  }

  Future<void> _confirmLeaveTeam(
    BuildContext context,
    HackMatchStore store,
    Team team,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave team?'),
        content: Text('Are you sure you want to leave "${team.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _runGuarded(
        context,
        () => store.leaveTeam(team.id),
        successMessage: 'You left ${team.name}.',
      );
    }
  }

  Future<void> _confirmCancelInvitation(
    BuildContext context,
    HackMatchStore store,
    TeamMember invite,
    String studentName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel invitation?'),
        content: Text('Cancel the pending invitation for $studentName?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel Invite'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _runGuarded(
        context,
        () => store.cancelTeamInvitation(invite.id),
        successMessage: 'Cancelled invitation for $studentName.',
      );
    }
  }

  Future<void> _confirmDeleteTeam(
    BuildContext context,
    HackMatchStore store,
    Team team,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete team?'),
        content: Text(
          'Delete "${team.name}"? Member records and invitations will be removed. Linked tasks stay on the hackathon.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _runGuarded(context, () => store.deleteTeam(team.id));
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final team = store.teamById(teamId);
    final me = store.currentUser;

    if (team == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Team Details')),
        body: const Center(child: Text('This team is no longer available.')),
      );
    }

    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isLeader = me != null && team.isLeader(me.id);
    final isMember = store.isCurrentUserInTeam(team.id);
    final activeMembers = store.membersForTeam(team.id, activeOnly: true);
    final teamInvitations = store
        .membersForTeam(team.id)
        .where((m) => m.isInvitationRecord)
        .toList();
    final isFull = activeMembers.length >= team.maxMembers;
    final myRecord = me != null ? store.membershipFor(team.id, me.id) : null;
    final recommendations = isLeader
        ? store.recommendedTeammatesForTeam(team.id).take(3).toList()
        : const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Details'),
        actions: [
          if (isLeader) ...[
            IconButton(
              tooltip: 'Edit team',
              onPressed: () => TeamFormSheet.show(context, existing: team),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete team',
              onPressed: () => _confirmDeleteTeam(context, store, team),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colors.primary, colors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (isLeader) const _TeamHeroPill(label: 'Team Leader'),
                    _TeamHeroPill(
                      label: '${activeMembers.length}/${team.maxMembers} members',
                    ),
                    if (isFull) const _TeamHeroPill(label: 'Full'),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  team.name,
                  style: textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  store.hackathonTitle(team.hackathonId),
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
                if (team.targetTrack.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Track: ${team.targetTrack}',
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (activeMembers.length / team.maxMembers).clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.key_outlined, size: 16, color: Colors.white70),
                    const SizedBox(width: 6),
                    Text(
                      'Invite code: ${team.inviteCode}',
                      style: textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Copy invite code',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: team.inviteCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Invite code copied.')),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 18, color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (team.ideaSummary.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Description / Idea',
                      style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(team.ideaSummary, style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
          ],
          if (!isMember) ...[
            const SizedBox(height: 12),
            if (myRecord != null && myRecord.status == 'invited')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _runGuarded(
                        context,
                        () => store.rejectTeamInvitation(myRecord.id),
                        successMessage: 'Invitation declined.',
                      ),
                      child: const Text('Reject Invite'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: isFull
                          ? null
                          : () => _runGuarded(
                                context,
                                () => store.acceptTeamInvitation(myRecord.id),
                                successMessage: 'Joined ${team.name}!',
                              ),
                      child: Text(isFull ? 'Team Full' : 'Accept Invite'),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isFull
                      ? null
                      : () => _runGuarded(
                            context,
                            () => store.joinTeam(team.id),
                            successMessage: 'Joined ${team.name}!',
                          ),
                  icon: Icon(isFull ? Icons.block : Icons.group_add_outlined),
                  label: Text(isFull ? 'Team Has Reached Capacity' : 'Join Team'),
                ),
              ),
          ],
          const SizedBox(height: 14),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Members (${activeMembers.length}/${team.maxMembers})',
                        style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      if (isMember)
                        TextButton.icon(
                          onPressed: isLeader
                              ? () => ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Transfer leadership before leaving, or delete the team.',
                                      ),
                                    ),
                                  )
                              : () => _confirmLeaveTeam(context, store, team),
                          icon: const Icon(Icons.logout, size: 16),
                          label: const Text('Leave'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final member in activeMembers) ...[
                    _MemberRow(
                      member: member,
                      studentName: store.studentById(member.studentId)?.name ?? 'Student',
                      isTeamLeader: team.isLeader(member.studentId),
                      isCurrentUser: me != null && member.studentId == me.id,
                      canManage: isLeader,
                      onTapProfile: () =>
                          AppRoutes.openStudentProfile(context, member.studentId),
                      onEditRole: () => _editMemberRole(
                        context,
                        store,
                        member,
                        store.studentById(member.studentId)?.name ?? 'Student',
                      ),
                      onTransferLeadership: () => _confirmTransferLeadership(
                        context,
                        store,
                        team,
                        member.studentId,
                        store.studentById(member.studentId)?.name ?? 'Student',
                      ),
                      onRemove: () => _confirmRemoveMember(
                        context,
                        store,
                        team,
                        member.studentId,
                        store.studentById(member.studentId)?.name ?? 'Student',
                      ),
                    ),
                    const Divider(height: 12),
                  ],
                ],
              ),
            ),
          ),
          if (isLeader) ...[
            const SizedBox(height: 14),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Invitations (${teamInvitations.length})',
                          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () =>
                              AppRoutes.openSkillMatching(context, teamId: team.id),
                          icon: const Icon(Icons.person_add_alt_1, size: 16),
                          label: const Text('Invite'),
                        ),
                      ],
                    ),
                    if (teamInvitations.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'No invitations sent yet. Invite recommended teammates below.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      for (final invite in teamInvitations)
                        _TeamInvitationRow(
                          invite: invite,
                          studentName:
                              store.studentById(invite.studentId)?.name ?? 'Student',
                          teamIsFull: isFull,
                          onTapStudent: () => AppRoutes.openStudentProfile(
                            context,
                            invite.studentId,
                            inviteTeamId: team.id,
                          ),
                          onCancel: () => _confirmCancelInvitation(
                            context,
                            store,
                            invite,
                            store.studentById(invite.studentId)?.name ?? 'Student',
                          ),
                          onAcceptRequest: () => _runGuarded(
                            context,
                            () => store.acceptTeamInvitation(invite.id),
                            successMessage:
                                '${store.studentById(invite.studentId)?.name ?? 'Student'} joined ${team.name}!',
                          ),
                          onRejectRequest: () => _runGuarded(
                            context,
                            () => store.rejectTeamInvitation(invite.id),
                            successMessage: 'Request declined.',
                          ),
                          onReinvite: () => _runGuarded(
                            context,
                            () => store.inviteStudentToTeam(
                              teamId: team.id,
                              studentId: invite.studentId,
                              role: invite.role,
                            ),
                            successMessage:
                                'Re-invited ${store.studentById(invite.studentId)?.name ?? 'Student'}.',
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Recommended Teammates',
                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () =>
                      AppRoutes.openSkillMatching(context, teamId: team.id),
                  child: const Text('See all'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final match in recommendations) ...[
              Builder(
                builder: (context) {
                  final record = store.membershipFor(team.id, match.student.id);
                  final isPending = record != null && record.isPending;
                  final isPast = record != null &&
                      (record.status == 'rejected' || record.status == 'cancelled');
                  final label = isPending
                      ? 'Pending'
                      : isFull
                          ? 'Team Full'
                          : isPast
                              ? 'Re-invite'
                              : 'Invite';
                  final enabled = !isPending && !isFull;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MatchCard(
                      match: match,
                      actionLabel: label,
                      actionEnabled: enabled,
                      onAction: () => _runGuarded(
                        context,
                        () => store.inviteStudentToTeam(
                          teamId: team.id,
                          studentId: match.student.id,
                        ),
                        successMessage:
                            'Invitation sent to ${match.student.name}.',
                      ),
                      onTap: () => AppRoutes.openStudentProfile(
                        context,
                        match.student.id,
                        inviteTeamId: team.id,
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _TeamHeroPill extends StatelessWidget {
  const _TeamHeroPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.studentName,
    required this.isTeamLeader,
    required this.isCurrentUser,
    required this.canManage,
    required this.onTapProfile,
    required this.onEditRole,
    required this.onTransferLeadership,
    required this.onRemove,
  });

  final TeamMember member;
  final String studentName;
  final bool isTeamLeader;
  final bool isCurrentUser;
  final bool canManage;
  final VoidCallback onTapProfile;
  final VoidCallback onEditRole;
  final VoidCallback onTransferLeadership;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTapProfile,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: colors.primaryContainer,
              child: Text(
                studentName.isNotEmpty ? studentName[0] : '?',
                style: TextStyle(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          isCurrentUser ? '$studentName (You)' : studentName,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isTeamLeader) ...[
                        const SizedBox(width: 6),
                        StatusBadge(label: 'Leader', color: colors.primary),
                      ],
                    ],
                  ),
                  Text(
                    member.role,
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (canManage)
              PopupMenuButton<String>(
                tooltip: 'Manage $studentName',
                onSelected: (value) {
                  switch (value) {
                    case 'role':
                      onEditRole();
                    case 'leader':
                      onTransferLeadership();
                    case 'remove':
                      onRemove();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'role', child: Text('Edit role')),
                  if (!isTeamLeader)
                    const PopupMenuItem(
                      value: 'leader',
                      child: Text('Make team leader'),
                    ),
                  if (!isTeamLeader)
                    const PopupMenuItem(
                      value: 'remove',
                      child: Text('Remove member'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _TeamInvitationRow extends StatelessWidget {
  const _TeamInvitationRow({
    required this.invite,
    required this.studentName,
    required this.teamIsFull,
    required this.onTapStudent,
    required this.onCancel,
    required this.onAcceptRequest,
    required this.onRejectRequest,
    required this.onReinvite,
  });

  final TeamMember invite;
  final String studentName;
  final bool teamIsFull;
  final VoidCallback onTapStudent;
  final VoidCallback onCancel;
  final VoidCallback onAcceptRequest;
  final VoidCallback onRejectRequest;
  final VoidCallback onReinvite;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final statusColor = switch (invite.status) {
      'member' => Colors.green.shade700,
      'invited' || 'requested' => Colors.orange.shade800,
      'rejected' => Colors.red.shade700,
      _ => colors.outline,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTapStudent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    studentName,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    invite.status == 'requested'
                        ? 'Join request • ${invite.role}'
                        : invite.role,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
          StatusBadge(label: invite.invitationStatusLabel, color: statusColor),
          if (invite.status == 'invited')
            IconButton(
              tooltip: 'Cancel invitation for $studentName',
              visualDensity: VisualDensity.compact,
              onPressed: onCancel,
              icon: const Icon(Icons.close, size: 18),
            )
          else if (invite.status == 'requested') ...[
            IconButton(
              tooltip: 'Accept request from $studentName',
              visualDensity: VisualDensity.compact,
              onPressed: teamIsFull ? null : onAcceptRequest,
              icon: Icon(Icons.check, size: 18, color: Colors.green.shade700),
            ),
            IconButton(
              tooltip: 'Decline request from $studentName',
              visualDensity: VisualDensity.compact,
              onPressed: onRejectRequest,
              icon: Icon(Icons.close, size: 18, color: Colors.red.shade700),
            ),
          ] else if (invite.status == 'rejected' || invite.status == 'cancelled')
            TextButton(
              onPressed: teamIsFull ? null : onReinvite,
              child: const Text('Re-invite'),
            ),
        ],
      ),
    );
  }
}
