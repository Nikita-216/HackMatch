class TeamMember {
  const TeamMember({
    required this.id,
    required this.teamId,
    required this.studentId,
    required this.role,
    this.status = 'member',
    this.invitedBy,
    required this.createdAt,
    this.joinedAt,
    this.updatedAt,
  });

  final String id;
  final String teamId;
  final String studentId;
  final String role;
  final String status;
  final String? invitedBy;
  final String createdAt;
  final String? joinedAt;
  final String? updatedAt;

  bool get isActiveMember => status == 'member';
  bool get isPending => status == 'invited' || status == 'requested';
  bool get isInvitationRecord => invitedBy != null || status != 'member';

  String get invitationStatusLabel {
    switch (status) {
      case 'member':
        return 'Accepted';
      case 'invited':
      case 'requested':
        return 'Pending';
      case 'rejected':
        return 'Rejected';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  TeamMember copyWith({
    String? id,
    String? teamId,
    String? studentId,
    String? role,
    String? status,
    String? invitedBy,
    String? createdAt,
    String? joinedAt,
    bool clearJoinedAt = false,
    String? updatedAt,
  }) =>
      TeamMember(
        id: id ?? this.id,
        teamId: teamId ?? this.teamId,
        studentId: studentId ?? this.studentId,
        role: role ?? this.role,
        status: status ?? this.status,
        invitedBy: invitedBy ?? this.invitedBy,
        createdAt: createdAt ?? this.createdAt,
        joinedAt: clearJoinedAt ? null : (joinedAt ?? this.joinedAt),
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toDbMap() => {
        'id': id,
        'team_id': teamId,
        'student_id': studentId,
        'role': role,
        'status': status,
        'invited_by': invitedBy,
        'created_at': createdAt,
        'joined_at': joinedAt,
        'updated_at': updatedAt,
      };

  factory TeamMember.fromDbMap(Map<String, Object?> map) => TeamMember(
        id: map['id']! as String,
        teamId: map['team_id']! as String,
        studentId: map['student_id']! as String,
        role: map['role']! as String,
        status: map['status'] as String? ?? 'member',
        invitedBy: map['invited_by'] as String?,
        createdAt: map['created_at']! as String,
        joinedAt: map['joined_at'] as String?,
        updatedAt: map['updated_at'] as String?,
      );
}
