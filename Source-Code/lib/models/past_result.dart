class PastResult {
  const PastResult({
    required this.id,
    this.hackathonId,
    required this.eventTitle,
    this.teamName = '',
    required this.projectTitle,
    this.track = '',
    required this.placement,
    this.prizeWon = '',
    this.projectUrl = '',
    required this.eventDate,
    this.takeaways = '',
    required this.createdAt,
  });

  final String id;
  final String? hackathonId;
  final String eventTitle;
  final String teamName;
  final String projectTitle;
  final String track;
  final String placement;
  final String prizeWon;
  final String projectUrl;
  final String eventDate;
  final String takeaways;
  final String createdAt;

  Map<String, Object?> toDbMap() => {
        'id': id,
        'hackathon_id': hackathonId,
        'event_title': eventTitle,
        'team_name': teamName,
        'project_title': projectTitle,
        'track': track,
        'placement': placement,
        'prize_won': prizeWon,
        'project_url': projectUrl,
        'event_date': eventDate,
        'takeaways': takeaways,
        'created_at': createdAt,
      };

  factory PastResult.fromDbMap(Map<String, Object?> map) => PastResult(
        id: map['id']! as String,
        hackathonId: map['hackathon_id'] as String?,
        eventTitle: map['event_title']! as String,
        teamName: map['team_name'] as String? ?? '',
        projectTitle: map['project_title']! as String,
        track: map['track'] as String? ?? '',
        placement: map['placement']! as String,
        prizeWon: map['prize_won'] as String? ?? '',
        projectUrl: map['project_url'] as String? ?? '',
        eventDate: map['event_date']! as String,
        takeaways: map['takeaways'] as String? ?? '',
        createdAt: map['created_at']! as String,
      );
}
