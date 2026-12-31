import 'dart:convert';

class StudentSkill {
  const StudentSkill({
    required this.name,
    required this.category,
    required this.proficiency,
  });

  final String name;
  final String category;
  final int proficiency;

  Map<String, Object> toMap() => {
        'name': name.trim(),
        'category': category.trim(),
        'proficiency': proficiency.clamp(1, 5),
      };

  static StudentSkill? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name'];
    final category = raw['category'];
    final proficiency = raw['proficiency'];
    if (name is! String || name.trim().isEmpty) return null;
    if (category is! String || category.trim().isEmpty) return null;
    if (proficiency is! num) return null;
    return StudentSkill(
      name: name.trim(),
      category: category.trim(),
      proficiency: proficiency.round().clamp(1, 5),
    );
  }

  static List<StudentSkill> decodeList(String rawJson) {
    if (rawJson.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return const [];
      final skills = <StudentSkill>[];
      for (final item in decoded) {
        final parsed = fromMap(item);
        if (parsed != null) skills.add(parsed);
      }
      return skills;
    } on FormatException {
      return const [];
    }
  }

  static String encodeList(List<StudentSkill> skills) =>
      jsonEncode(skills.map((skill) => skill.toMap()).toList());
}

class Student {
  const Student({
    required this.id,
    required this.name,
    required this.email,
    required this.college,
    required this.yearOfStudy,
    required this.primaryRole,
    required this.skills,
    this.bio = '',
    this.githubUrl = '',
    this.availability = 'available',
    this.isCurrentUser = false,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String college;
  final int yearOfStudy;
  final String primaryRole;
  final List<StudentSkill> skills;
  final String bio;
  final String githubUrl;
  final String availability;
  final bool isCurrentUser;
  final String createdAt;

  String get skillsJson => StudentSkill.encodeList(skills);

  Map<String, Object?> toDbMap() => {
        'id': id,
        'name': name,
        'email': email,
        'college': college,
        'year_of_study': yearOfStudy,
        'primary_role': primaryRole,
        'skills_json': skillsJson,
        'bio': bio,
        'github_url': githubUrl,
        'availability': availability,
        'is_current_user': isCurrentUser ? 1 : 0,
        'created_at': createdAt,
      };

  factory Student.fromDbMap(Map<String, Object?> map) => Student(
        id: map['id']! as String,
        name: map['name']! as String,
        email: map['email']! as String,
        college: map['college']! as String,
        yearOfStudy: map['year_of_study']! as int,
        primaryRole: map['primary_role']! as String,
        skills: StudentSkill.decodeList(map['skills_json'] as String? ?? '[]'),
        bio: map['bio'] as String? ?? '',
        githubUrl: map['github_url'] as String? ?? '',
        availability: map['availability'] as String? ?? 'available',
        isCurrentUser: (map['is_current_user'] as int? ?? 0) == 1,
        createdAt: map['created_at']! as String,
      );
}
