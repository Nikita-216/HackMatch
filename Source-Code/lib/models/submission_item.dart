class SubmissionItem {
  const SubmissionItem({
    required this.id,
    required this.hackathonId,
    this.teamId,
    required this.label,
    this.itemType = 'link',
    this.urlOrValue = '',
    this.isRequired = true,
    this.isCompleted = false,
    this.notes = '',
    required this.updatedAt,
  });

  final String id;
  final String hackathonId;
  final String? teamId;
  final String label;
  final String itemType;
  final String urlOrValue;
  final bool isRequired;
  final bool isCompleted;
  final String notes;
  final String updatedAt;

  String get typeLabel {
    switch (itemType) {
      case 'repo':
        return 'GitHub Repo';
      case 'demo_video':
        return 'Demo Video';
      case 'deck':
        return 'Pitch Deck';
      case 'document':
        return 'Document';
      case 'deployment':
        return 'Deployment';
      default:
        return 'Link';
    }
  }

  String get statusLabel => isCompleted ? 'Completed' : 'Pending';

  bool get expectsUrl =>
      itemType == 'repo' ||
      itemType == 'demo_video' ||
      itemType == 'link' ||
      itemType == 'deployment';

  SubmissionItem copyWith({
    String? id,
    String? hackathonId,
    String? teamId,
    bool clearTeamId = false,
    String? label,
    String? itemType,
    String? urlOrValue,
    bool? isRequired,
    bool? isCompleted,
    String? notes,
    String? updatedAt,
  }) =>
      SubmissionItem(
        id: id ?? this.id,
        hackathonId: hackathonId ?? this.hackathonId,
        teamId: clearTeamId ? null : (teamId ?? this.teamId),
        label: label ?? this.label,
        itemType: itemType ?? this.itemType,
        urlOrValue: urlOrValue ?? this.urlOrValue,
        isRequired: isRequired ?? this.isRequired,
        isCompleted: isCompleted ?? this.isCompleted,
        notes: notes ?? this.notes,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toDbMap() => {
        'id': id,
        'hackathon_id': hackathonId,
        'team_id': teamId,
        'label': label,
        'item_type': itemType,
        'url_or_value': urlOrValue,
        'is_required': isRequired ? 1 : 0,
        'is_completed': isCompleted ? 1 : 0,
        'notes': notes,
        'updated_at': updatedAt,
      };

  factory SubmissionItem.fromDbMap(Map<String, Object?> map) => SubmissionItem(
        id: map['id']! as String,
        hackathonId: map['hackathon_id']! as String,
        teamId: map['team_id'] as String?,
        label: map['label']! as String,
        itemType: map['item_type'] as String? ?? 'link',
        urlOrValue: map['url_or_value'] as String? ?? '',
        isRequired: (map['is_required'] as int? ?? 1) == 1,
        isCompleted: (map['is_completed'] as int? ?? 0) == 1,
        notes: map['notes'] as String? ?? '',
        updatedAt: map['updated_at']! as String,
      );
}
