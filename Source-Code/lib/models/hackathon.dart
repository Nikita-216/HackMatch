import 'dart:convert';

class Hackathon {
  const Hackathon({
    required this.id,
    required this.title,
    required this.organizer,
    required this.mode,
    this.location = 'Online',
    required this.registrationDeadline,
    required this.startDate,
    required this.endDate,
    this.prizePool = '',
    this.tracks = const [],
    this.description = '',
    this.rules = '',
    this.registrationStatus = 'none',
    this.isBookmarked = false,
    this.userNotes = '',
    this.isCustom = false,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String organizer;
  final String mode;
  final String location;
  final String registrationDeadline;
  final String startDate;
  final String endDate;
  final String prizePool;
  final List<String> tracks;
  final String description;
  final String rules;
  final String registrationStatus;
  final bool isBookmarked;
  final String userNotes;
  final bool isCustom;
  final String createdAt;

  static List<String> decodeTracks(String rawJson) {
    if (rawJson.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return const [];
      return decoded.whereType<String>().where((t) => t.trim().isNotEmpty).toList();
    } on FormatException {
      return const [];
    }
  }

  Map<String, Object?> toDbMap() => {
        'id': id,
        'title': title,
        'organizer': organizer,
        'mode': mode,
        'location': location,
        'registration_deadline': registrationDeadline,
        'start_date': startDate,
        'end_date': endDate,
        'prize_pool': prizePool,
        'tracks_json': jsonEncode(tracks),
        'description': description,
        'rules': rules,
        'registration_status': registrationStatus,
        'is_bookmarked': isBookmarked ? 1 : 0,
        'user_notes': userNotes,
        'is_custom': isCustom ? 1 : 0,
        'created_at': createdAt,
      };

  factory Hackathon.fromDbMap(Map<String, Object?> map) => Hackathon(
        id: map['id']! as String,
        title: map['title']! as String,
        organizer: map['organizer']! as String,
        mode: map['mode']! as String,
        location: map['location'] as String? ?? 'Online',
        registrationDeadline: map['registration_deadline']! as String,
        startDate: map['start_date']! as String,
        endDate: map['end_date']! as String,
        prizePool: map['prize_pool'] as String? ?? '',
        tracks: decodeTracks(map['tracks_json'] as String? ?? '[]'),
        description: map['description'] as String? ?? '',
        rules: map['rules'] as String? ?? '',
        registrationStatus: map['registration_status'] as String? ?? 'none',
        isBookmarked: (map['is_bookmarked'] as int? ?? 0) == 1,
        userNotes: map['user_notes'] as String? ?? '',
        isCustom: (map['is_custom'] as int? ?? 0) == 1,
        createdAt: map['created_at']! as String,
      );

  Hackathon copyWith({
    String? id,
    String? title,
    String? organizer,
    String? mode,
    String? location,
    String? registrationDeadline,
    String? startDate,
    String? endDate,
    String? prizePool,
    List<String>? tracks,
    String? description,
    String? rules,
    String? registrationStatus,
    bool? isBookmarked,
    String? userNotes,
    bool? isCustom,
    String? createdAt,
  }) =>
      Hackathon(
        id: id ?? this.id,
        title: title ?? this.title,
        organizer: organizer ?? this.organizer,
        mode: mode ?? this.mode,
        location: location ?? this.location,
        registrationDeadline: registrationDeadline ?? this.registrationDeadline,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        prizePool: prizePool ?? this.prizePool,
        tracks: tracks ?? this.tracks,
        description: description ?? this.description,
        rules: rules ?? this.rules,
        registrationStatus: registrationStatus ?? this.registrationStatus,
        isBookmarked: isBookmarked ?? this.isBookmarked,
        userNotes: userNotes ?? this.userNotes,
        isCustom: isCustom ?? this.isCustom,
        createdAt: createdAt ?? this.createdAt,
      );
}
