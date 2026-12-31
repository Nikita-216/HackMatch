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
