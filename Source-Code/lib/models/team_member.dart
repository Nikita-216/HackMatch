class TeamMember {
  const TeamMember({
    required this.id,
    required this.teamId,
    required this.studentId,
    required this.role,
    this.status = 'member',
    required this.createdAt,
    this.joinedAt,
  });

  final String id;
  final String teamId;
  final String studentId;
  final String role;
  final String status;
  final String createdAt;
  final String? joinedAt;

  Map<String, Object?> toDbMap() => {
        'id': id,
        'team_id': teamId,
        'student_id': studentId,
        'role': role,
        'status': status,
        'created_at': createdAt,
        'joined_at': joinedAt,
      };

  factory TeamMember.fromDbMap(Map<String, Object?> map) => TeamMember(
        id: map['id']! as String,
        teamId: map['team_id']! as String,
        studentId: map['student_id']! as String,
        role: map['role']! as String,
        status: map['status'] as String? ?? 'member',
        createdAt: map['created_at']! as String,
        joinedAt: map['joined_at'] as String?,
      );
}
