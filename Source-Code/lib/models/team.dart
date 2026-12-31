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
    required this.createdAt,
  });

  final String id;
  final String hackathonId;
  final String name;
  final String targetTrack;
  final String ideaSummary;
  final String inviteCode;
  final int maxMembers;
  final String createdBy;
  final String createdAt;

  Map<String, Object?> toDbMap() => {
        'id': id,
        'hackathon_id': hackathonId,
        'name': name,
        'target_track': targetTrack,
        'idea_summary': ideaSummary,
        'invite_code': inviteCode,
        'max_members': maxMembers,
        'created_by': createdBy,
        'created_at': createdAt,
      };

  factory Team.fromDbMap(Map<String, Object?> map) => Team(
        id: map['id']! as String,
        hackathonId: map['hackathon_id']! as String,
        name: map['name']! as String,
        targetTrack: map['target_track'] as String? ?? '',
        ideaSummary: map['idea_summary'] as String? ?? '',
        inviteCode: map['invite_code']! as String,
        maxMembers: map['max_members'] as int? ?? 4,
        createdBy: map['created_by']! as String,
        createdAt: map['created_at']! as String,
      );
}
