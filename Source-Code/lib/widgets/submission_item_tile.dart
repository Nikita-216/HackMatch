import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/submission_item.dart';
import 'status_badge.dart';

class SubmissionItemTile extends StatelessWidget {
  const SubmissionItemTile({
    super.key,
    required this.item,
    required this.hackathonTitle,
    this.teamName,
    required this.onToggleCompleted,
    required this.onEdit,
    required this.onDelete,
  });

  final SubmissionItem item;
  final String hackathonTitle;
  final String? teamName;
  final VoidCallback onToggleCompleted;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  IconData _iconForType(String type) {
    switch (type) {
      case 'repo':
        return Icons.code;
      case 'demo_video':
        return Icons.videocam_outlined;
      case 'deck':
        return Icons.slideshow_outlined;
      case 'document':
        return Icons.description_outlined;
      case 'deployment':
        return Icons.rocket_launch_outlined;
      default:
        return Icons.link;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 10, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              tooltip: item.isCompleted
                  ? 'Mark deliverable pending'
                  : 'Mark deliverable completed',
              onPressed: onToggleCompleted,
              icon: Icon(
                item.isCompleted
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: item.isCompleted
                    ? Colors.green.shade700
                    : colors.onSurfaceVariant,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.label,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            decoration: item.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit ${item.label}',
                        visualDensity: VisualDensity.compact,
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                      ),
                      IconButton(
                        tooltip: 'Delete ${item.label}',
                        visualDensity: VisualDensity.compact,
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, size: 18),
                      ),
                    ],
                  ),
                  Text(
                    [
                      hackathonTitle,
                      ?teamName,
                    ].join(' • '),
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusBadge(
                        label: item.typeLabel,
                        color: colors.primary,
                        icon: _iconForType(item.itemType),
                      ),
                      StatusBadge(
                        label: item.isRequired ? 'Required' : 'Optional',
                        color: item.isRequired
                            ? Colors.orange.shade800
                            : colors.outline,
                      ),
                      StatusBadge(
                        label: item.statusLabel,
                        color: item.isCompleted
                            ? Colors.green.shade700
                            : colors.secondary,
                      ),
                    ],
                  ),
                  if (item.urlOrValue.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.urlOrValue,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy link',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: item.urlOrValue),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Copied to clipboard.')),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 15),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (item.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      item.notes,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
