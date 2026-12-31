import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/note_model.dart';
import '../../../state/notes_state.dart';
import 'label_chip.dart';

class NoteCard extends StatelessWidget {
  final NoteModel note;
  final NotesState notesState;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;

  const NoteCard({
    super.key,
    required this.note,
    required this.notesState,
    required this.onTap,
    required this.onTogglePin,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textMuted = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final dateStr = DateFormat('MMM d, yyyy').format(note.updatedAt);

    // Resolve labels
    final assignedLabels = note.labelIds
        .map((id) => notesState.getLabelById(id))
        .whereType<dynamic>()
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141414) : surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: note.isPinned
              ? AppColors.crimson.withAlpha(90)
              : borderColor.withAlpha(150),
          width: note.isPinned ? 1.0 : 0.8,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Reminder meta & understated pin toggle
                if (note.reminderDateTime != null || note.isPinned) ...[
                  Row(
                    children: [
                      if (note.reminderDateTime != null) ...[
                        Icon(
                          Icons.alarm_rounded,
                          size: 12,
                          color: AppColors.crimson.withAlpha(220),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            DateFormat('MMM d • hh:mm a')
                                .format(note.reminderDateTime!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.crimson,
                            ),
                          ),
                        ),
                      ] else
                        const Spacer(),
                      IconButton(
                        icon: Icon(
                          note.isPinned
                              ? Icons.push_pin_rounded
                              : Icons.push_pin_outlined,
                          size: 17,
                          color: note.isPinned ? AppColors.crimson : textMuted,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: note.isPinned ? 'Unpin note' : 'Pin note',
                        onPressed: onTogglePin,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ] else ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      icon: Icon(
                        Icons.push_pin_outlined,
                        size: 17,
                        color: textMuted.withAlpha(160),
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Pin note',
                      onPressed: onTogglePin,
                    ),
                  ),
                ],

                // Note Title
                if (note.title.isNotEmpty)
                  Text(
                    note.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      fontSize: 16,
                    ),
                  ),

                if (note.title.isNotEmpty && note.content.isNotEmpty)
                  const SizedBox(height: 6),

                // Note Content preview (clean plain-text)
                if (note.content.isNotEmpty)
                  Text(
                    note.content,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      color: textMuted,
                      height: 1.45,
                      fontSize: 13,
                    ),
                  ),

                const SizedBox(height: 12),

                // Assigned Labels Chips Row
                if (assignedLabels.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: assignedLabels.map((label) {
                      return LabelChipWidget(label: label, compact: true);
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                ],

                // Footer: Date modified
                Row(
                  children: [
                    Icon(Icons.access_time_rounded, size: 12, color: textMuted),
                    const SizedBox(width: 4),
                    Text(
                      dateStr,
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
