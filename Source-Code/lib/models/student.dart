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

  StudentSkill copyWith({
    String? name,
    String? category,
    int? proficiency,
  }) =>
      StudentSkill(
        name: name ?? this.name,
        category: category ?? this.category,
        proficiency: (proficiency ?? this.proficiency).clamp(1, 5),
      );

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

  static String proficiencyLabel(int level) {
    switch (level.clamp(1, 5)) {
      case 1:
        return 'Beginner';
      case 2:
        return 'Basic';
      case 3:
        return 'Intermediate';
      case 4:
        return 'Strong';
      case 5:
        return 'Expert';
      default:
        return 'Intermediate';
    }
  }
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
    this.interests = const [],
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
  final List<String> interests;
  final String bio;
  final String githubUrl;
  final String availability;
  final bool isCurrentUser;
  final String createdAt;

  String get skillsJson => StudentSkill.encodeList(skills);
  String get interestsJson => encodeInterests(interests);

  StudentSkill? skillNamed(String name) {
    final target = name.trim().toLowerCase();
    for (final skill in skills) {
      if (skill.name.trim().toLowerCase() == target) return skill;
    }
    return null;
  }

  static List<String> decodeInterests(String rawJson) {
    if (rawJson.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return const [];
      return decoded
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    } on FormatException {
      return const [];
    }
  }

  static String encodeInterests(List<String> interests) => jsonEncode(
        interests
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList(),
      );

  Student copyWith({
    String? id,
    String? name,
    String? email,
    String? college,
    int? yearOfStudy,
    String? primaryRole,
    List<StudentSkill>? skills,
    List<String>? interests,
    String? bio,
    String? githubUrl,
    String? availability,
    bool? isCurrentUser,
    String? createdAt,
  }) =>
      Student(
        id: id ?? this.id,
        name: name ?? this.name,
        email: email ?? this.email,
        college: college ?? this.college,
        yearOfStudy: yearOfStudy ?? this.yearOfStudy,
        primaryRole: primaryRole ?? this.primaryRole,
        skills: skills ?? this.skills,
        interests: interests ?? this.interests,
        bio: bio ?? this.bio,
        githubUrl: githubUrl ?? this.githubUrl,
        availability: availability ?? this.availability,
        isCurrentUser: isCurrentUser ?? this.isCurrentUser,
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, Object?> toDbMap() => {
        'id': id,
        'name': name,
        'email': email,
        'college': college,
        'year_of_study': yearOfStudy,
        'primary_role': primaryRole,
        'skills_json': skillsJson,
        'interests_json': interestsJson,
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
        interests: decodeInterests(map['interests_json'] as String? ?? '[]'),
        bio: map['bio'] as String? ?? '',
        githubUrl: map['github_url'] as String? ?? '',
        availability: map['availability'] as String? ?? 'available',
        isCurrentUser: (map['is_current_user'] as int? ?? 0) == 1,
        createdAt: map['created_at']! as String,
      );
}
