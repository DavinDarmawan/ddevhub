import 'package:flutter/material.dart';
import '../models/task_model.dart';

class HeroBanner extends StatelessWidget {
  final List<TaskModel> tasks;

  const HeroBanner({super.key, required this.tasks});

  @override
  Widget build(BuildContext context) {
    final pendingCount = tasks.where((t) => t.isPending).length;
    final lateCount = tasks.where((t) => t.isLate).length;
    final completedCount = tasks.where((t) => t.isCompleted).length;
    final totalCount = tasks.length;
    final progress = totalCount > 0 ? (completedCount / totalCount) : 0.0;
    final percentage = (progress * 100).toInt();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF312E81), // Indigo 900
            Color(0xFF4338CA), // Indigo 700
            Color(0xFF6366F1), // Indigo 500
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4338CA).withValues(alpha: 0.35),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row Status Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: pendingCount > 0 ? const Color(0xFFFBBF24) : const Color(0xFF34D399),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          pendingCount > 0 ? '$pendingCount Tugas Menunggu' : 'Semua Tugas Beres! 🎉',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Text(
                '$percentage% Selesai',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Main Question / Motivational Title
          Text(
            pendingCount > 0
                ? 'Tinggal $pendingCount tugas lagi untuk diselesaikan!'
                : 'Luar biasa! Tidak ada tugas tertunda saat ini.',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$completedCount dari $totalCount total tugas semester ini telah dikerjakan.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)), // Sky blue
            ),
          ),
          const SizedBox(height: 18),

          // Mini Stat Counters
          Row(
            children: [
              _buildMiniStat(
                label: 'Belum Selesai',
                value: '$pendingCount',
                bgColor: Colors.white.withValues(alpha: 0.15),
                textColor: const Color(0xFFFDE68A),
              ),
              const SizedBox(width: 8),
              _buildMiniStat(
                label: 'Lewat Batas',
                value: '$lateCount',
                bgColor: Colors.white.withValues(alpha: 0.15),
                textColor: const Color(0xFFFCA5A5),
              ),
              const SizedBox(width: 8),
              _buildMiniStat(
                label: 'Selesai Aman',
                value: '$completedCount',
                bgColor: Colors.white.withValues(alpha: 0.15),
                textColor: const Color(0xFFA7F3D0),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat({
    required String label,
    required String value,
    required Color bgColor,
    required Color textColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: textColor,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
