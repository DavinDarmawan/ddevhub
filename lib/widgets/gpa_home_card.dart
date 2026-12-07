import 'package:flutter/material.dart';
import '../models/gpa_model.dart';
import '../screens/gpa_screen.dart';
import '../services/auth_service.dart';
import '../services/gpa_service.dart';

class GpaHomeCard extends StatefulWidget {
  const GpaHomeCard({super.key});

  @override
  State<GpaHomeCard> createState() => _GpaHomeCardState();
}

class _GpaHomeCardState extends State<GpaHomeCard> {
  List<SemesterGpaRecord> _records = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadGpa();
  }

  Future<void> _loadGpa() async {
    final nim = AuthService.currentUser?.nim ?? '';
    final list = await GpaService.getRecords(nim);
    if (mounted) {
      setState(() {
        _records = list;
        _isLoading = false;
      });
    }
  }

  void _openGpaScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const GpaScreen()),
    );
    // Reload when returning from GpaScreen
    _loadGpa();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox.shrink();
    }

    final hasData = _records.isNotEmpty;
    final cgpa = GpaService.calculateCgpa(_records);
    final totalSks = GpaService.calculateTotalSks(_records);
    final predicate = GpaService.getPredicate(cgpa);

    return InkWell(
      onTap: _openGpaScreen,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasData ? const Color(0xFFC7D2FE) : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: hasData ? const Color(0xFF4F46E5).withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon Badge
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: hasData ? [const Color(0xFF4F46E5), const Color(0xFF7C3AED)] : [const Color(0xFF64748B), const Color(0xFF94A3B8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(Icons.school_rounded, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 14),

            // Middle Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'IPK Kumulatif',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      if (hasData) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${_records.length} Semester',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF4F46E5)),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  if (hasData) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          cgpa.toStringAsFixed(2),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          '/ 4.00',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF94A3B8)),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '• $predicate',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF16A34A)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$totalSks SKS lulus • Tap untuk kalkulator & simulasi',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ] else ...[
                    const Text(
                      'Hitung & Pantau IPK',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Simpan riwayat IPS & simulasi nilai kelulusan',
                      style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }
}
