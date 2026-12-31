class Team {
  const Team({
    required this.id,
    required this.hackathonId,
    required this.name,
    this.targetTrack = '',
    this.ideaSummary = '',
    required this.inviteCode,
    this.maxMembers = 4,
    required this.createdBy,
    String? leaderId,
    required this.createdAt,
  }) : leaderId = leaderId ?? createdBy;

  final String id;
  final String hackathonId;
  final String name;
  final String targetTrack;
  final String ideaSummary;
  final String inviteCode;
  final int maxMembers;
  final String createdBy;
  final String leaderId;
  final String createdAt;

  bool isLeader(String studentId) => leaderId == studentId;

  Team copyWith({
    String? id,
    String? hackathonId,
    String? name,
    String? targetTrack,
    String? ideaSummary,
    String? inviteCode,
    int? maxMembers,
    String? createdBy,
    String? leaderId,
    String? createdAt,
  }) =>
      Team(
        id: id ?? this.id,
        hackathonId: hackathonId ?? this.hackathonId,
        name: name ?? this.name,
        targetTrack: targetTrack ?? this.targetTrack,
        ideaSummary: ideaSummary ?? this.ideaSummary,
        inviteCode: inviteCode ?? this.inviteCode,
        maxMembers: maxMembers ?? this.maxMembers,
        createdBy: createdBy ?? this.createdBy,
        leaderId: leaderId ?? this.leaderId,
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, Object?> toDbMap() => {
        'id': id,
        'hackathon_id': hackathonId,
        'name': name,
        'target_track': targetTrack,
        'idea_summary': ideaSummary,
        'invite_code': inviteCode,
        'max_members': maxMembers,
        'created_by': createdBy,
        'leader_id': leaderId,
        'created_at': createdAt,
      };

  factory Team.fromDbMap(Map<String, Object?> map) {
    final createdBy = map['created_by']! as String;
    final leaderId = map['leader_id'] as String?;
    return Team(
      id: map['id']! as String,
      hackathonId: map['hackathon_id']! as String,
      name: map['name']! as String,
      targetTrack: map['target_track'] as String? ?? '',
      ideaSummary: map['idea_summary'] as String? ?? '',
      inviteCode: map['invite_code']! as String,
      maxMembers: map['max_members'] as int? ?? 4,
      createdBy: createdBy,
      leaderId: (leaderId != null && leaderId.isNotEmpty) ? leaderId : createdBy,
      createdAt: map['created_at']! as String,
    );
  }
}
