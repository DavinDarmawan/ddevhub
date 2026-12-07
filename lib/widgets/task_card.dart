import 'package:flutter/material.dart';
import '../models/task_model.dart';
import 'calendar_helper.dart';
import 'task_detail_sheet.dart';

class TaskCard extends StatelessWidget {
  final TaskModel task;

  const TaskCard({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    Color cardBorder;
    Color accentBarColor;
    Color badgeBg;
    Color badgeText;
    IconData badgeIcon;

    if (task.isLate) {
      cardBorder = const Color(0xFFFECDD3);
      accentBarColor = const Color(0xFFE11D48); // Rose / Red
      badgeBg = const Color(0xFFFFE4E6);
      badgeText = const Color(0xFFBE123C);
      badgeIcon = Icons.warning_amber_rounded;
    } else if (task.isPending) {
      final due = task.dueDateTime;
      final isUrgent = due != null && due.difference(DateTime.now()).inHours < 24;
      cardBorder = isUrgent ? const Color(0xFFFED7AA) : const Color(0xFFFDE68A);
      accentBarColor = isUrgent ? const Color(0xFFF97316) : const Color(0xFFF59E0B);
      badgeBg = isUrgent ? const Color(0xFFFFEDD5) : const Color(0xFFFEF3C7);
      badgeText = isUrgent ? const Color(0xFFC2410C) : const Color(0xFFB45309);
      badgeIcon = Icons.hourglass_top_rounded;
    } else {
      cardBorder = const Color(0xFFA7F3D0);
      accentBarColor = const Color(0xFF10B981); // Emerald
      badgeBg = const Color(0xFFD1FAE5);
      badgeText = const Color(0xFF047857);
      badgeIcon = Icons.check_circle_rounded;
    }

    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (ctx) => TaskDetailSheet(task: task),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cardBorder, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Accent Color Bar
              Container(
                width: 6,
                color: accentBarColor,
              ),

              // Card Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Matkul & Sesi
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF2FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                task.courseName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF4338CA),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              task.formattedSession,
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Task Title
                      Text(
                        task.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          height: 1.3,
                        ),
                      ),
                      if (task.description != null && task.description!.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          task.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),

                      // Divider
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      const SizedBox(height: 10),

                      // Deadline & Status Pill
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.alarm_rounded, size: 15, color: Color(0xFF94A3B8)),
                              const SizedBox(width: 5),
                              Text(
                                '${task.dueDate ?? ""} ${task.dueTime ?? ""}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                Icon(badgeIcon, size: 12, color: badgeText),
                                const SizedBox(width: 4),
                                Text(
                                  task.dynamicTimeDiffText,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: badgeText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => CalendarHelper.addToGoogleCalendar(task),
                              icon: const Icon(Icons.event_available_rounded, size: 16, color: Color(0xFF2563EB)),
                              label: const Text(
                                'Ke Calendar',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: const Color(0xFFEFF6FF),
                                side: const BorderSide(color: Color(0xFFBFDBFE)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(vertical: 9),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => CalendarHelper.openElearning(),
                              icon: const Icon(Icons.open_in_new_rounded, size: 15),
                              label: const Text(
                                'Buka UTB',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: task.isPending ? const Color(0xFF4F46E5) : const Color(0xFF0F172A),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(vertical: 9),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
