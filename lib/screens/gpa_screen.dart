import 'package:flutter/material.dart';
import '../models/gpa_model.dart';
import '../services/auth_service.dart';
import '../services/gpa_service.dart';
import '../services/supabase_service.dart';

class GpaScreen extends StatefulWidget {
  const GpaScreen({super.key});

  @override
  State<GpaScreen> createState() => _GpaScreenState();
}

class _GpaScreenState extends State<GpaScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<SemesterGpaRecord> _records = [];
  bool _isLoading = true;

  // State untuk Tab Simulasi (kosong awalnya, otomatis ditarik dari matkul aktif mahasiswa)
  final List<CourseSimulationItem> _simulatedCourses = [];
  bool _isLoadingSimulatedCourses = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadRecords();
    _fetchCurrentSemesterCourses(showSnackBar: false);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String get _currentNim => AuthService.currentUser?.nim ?? '';

  Future<void> _loadRecords() async {
    setState(() => _isLoading = true);
    final list = await GpaService.getRecords(_currentNim);
    if (mounted) {
      setState(() {
        _records = list;
        _isLoading = false;
      });
    }
  }

  // Menarik mata kuliah semester ini dari database E-Learning/Supabase
  Future<void> _fetchCurrentSemesterCourses({bool showSnackBar = false}) async {
    if (_currentNim.isEmpty) return;
    setState(() => _isLoadingSimulatedCourses = true);

    try {
      final courses = await SupabaseService.fetchCoursesForStudent(_currentNim);
      if (courses.isNotEmpty) {
        setState(() {
          _simulatedCourses.clear();
          for (final c in courses) {
            _simulatedCourses.add(
              CourseSimulationItem(
                id: c.id.toString(),
                courseName: c.courseName,
                sks: 3, // Standar bobot perkuliahan UTB
                grade: 'A',
              ),
            );
          }
        });

        if (showSnackBar && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Berhasil menarik ${courses.length} mata kuliah semester aktif Anda!'),
              backgroundColor: const Color(0xFF16A34A),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        if (showSnackBar && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Belum ada jadwal mata kuliah yang ditemukan untuk akun ini.'),
              backgroundColor: Color(0xFFD97706),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error fetch semester courses: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingSimulatedCourses = false);
      }
    }
  }

  void _showAddEditSemesterDialog({SemesterGpaRecord? existing}) {
    final isEdit = existing != null;
    int semesterNum = existing?.semesterNumber ?? (_records.isEmpty ? 1 : _records.last.semesterNumber + 1);
    final sksCtrl = TextEditingController(text: existing != null ? existing.sks.toString() : '20');
    final ipsCtrl = TextEditingController(text: existing != null ? existing.ips.toStringAsFixed(2) : '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String? errorText;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(isEdit ? Icons.edit_note_rounded : Icons.bookmark_add_rounded, color: const Color(0xFF4F46E5), size: 22),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isEdit ? 'Edit Nilai Semester $semesterNum' : 'Tambah Nilai Semester',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Simpan hasil Indeks Prestasi Semester (IPS) untuk menghitung IPK.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 18),

                  if (errorText != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECDD3)),
                      ),
                      child: Text(errorText!, style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Pilihan Semester
                  const Text('Semester Ke-', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: semesterNum,
                        isExpanded: true,
                        items: List.generate(14, (i) => i + 1).map((s) {
                          return DropdownMenuItem<int>(
                            value: s,
                            child: Text('Semester $s', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          );
                        }).toList(),
                        onChanged: isEdit ? null : (val) {
                          if (val != null) setModalState(() => semesterNum = val);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Jumlah SKS
                  const Text('Total SKS Ditempuh', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                  const SizedBox(height: 6),
                  TextField(
                    controller: sksCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Contoh: 20',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      suffixText: 'SKS',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // IPS
                  const Text('Indeks Prestasi Semester (IPS)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                  const SizedBox(height: 6),
                  TextField(
                    controller: ipsCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      hintText: 'Contoh: 3.75',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      suffixText: '/ 4.00',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Catatan (Opsional)
                  const Text('Catatan / Tahun Ajaran (Opsional)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                  const SizedBox(height: 6),
                  TextField(
                    controller: noteCtrl,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Semester Ganjil 2024/2025',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            final sks = int.tryParse(sksCtrl.text.trim()) ?? 0;
                            final ips = double.tryParse(ipsCtrl.text.trim().replaceAll(',', '.')) ?? -1.0;

                            if (sks <= 0 || sks > 30) {
                              setModalState(() => errorText = 'SKS harus antara 1 sampai 30.');
                              return;
                            }
                            if (ips < 0.0 || ips > 4.0) {
                              setModalState(() => errorText = 'IPS harus bernilai antara 0.00 sampai 4.00.');
                              return;
                            }

                            final record = SemesterGpaRecord(
                              id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                              semesterNumber: semesterNum,
                              ips: double.parse(ips.toStringAsFixed(2)),
                              sks: sks,
                              note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                            );

                            final messenger = ScaffoldMessenger.of(this.context);
                            await GpaService.saveRecord(_currentNim, record);
                            if (ctx.mounted) Navigator.pop(ctx);
                            _loadRecords();

                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(isEdit ? '✅ Nilai Semester $semesterNum berhasil diperbarui!' : '✅ Semester $semesterNum berhasil disimpan!'),
                                backgroundColor: const Color(0xFF16A34A),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4F46E5),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _confirmDeleteRecord(SemesterGpaRecord record) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus Semester ${record.semesterNumber}?', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text('Data nilai semester ini akan dihapus dari perhitungan IPK.', style: TextStyle(fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              await GpaService.deleteRecord(_currentNim, record.id);
              _loadRecords();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Semester ${record.semesterNumber} dihapus.'), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _confirmResetAllRecords() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Kosongkan Riwayat IPS?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text(
          'Semua data semester tersimpan akan dihapus dan nilai IPK direset menjadi 0.00 agar Anda dapat mulai mengisi dari Semester 1.',
          style: TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              await GpaService.clearAll(_currentNim);
              _loadRecords();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Riwayat IPS telah dikosongkan.'), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text('Kosongkan Semua'),
          ),
        ],
      ),
    );
  }

  // Menghitung estimasi IPS simulasi
  double get _simulatedIps {
    int totalSks = 0;
    double totalPoints = 0.0;
    for (final c in _simulatedCourses) {
      totalSks += c.sks;
      totalPoints += c.totalPoints;
    }
    if (totalSks == 0) return 0.0;
    return double.parse((totalPoints / totalSks).toStringAsFixed(2));
  }

  int get _simulatedTotalSks {
    int total = 0;
    for (final c in _simulatedCourses) {
      total += c.sks;
    }
    return total;
  }

  // Proyeksi IPK jika simulasi digabung dengan riwayat yang sudah ada
  double get _projectedCgpa {
    final existingSks = GpaService.calculateTotalSks(_records);
    final existingPoints = _records.fold<double>(0.0, (sum, r) => sum + r.totalPoints);

    final combinedSks = existingSks + _simulatedTotalSks;
    final combinedPoints = existingPoints + (_simulatedCourses.fold<double>(0.0, (sum, c) => sum + c.totalPoints));

    if (combinedSks == 0) return 0.0;
    return double.parse((combinedPoints / combinedSks).toStringAsFixed(2));
  }

  void _showAddSimulatedCourseDialog() {
    final nameCtrl = TextEditingController();
    int sks = 3;
    String grade = 'A';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Tambah Mata Kuliah Simulasi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nama Mata Kuliah',
                    hintText: 'Contoh: Pemrograman Mobile',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: sks,
                        decoration: InputDecoration(
                          labelText: 'SKS',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: [1, 2, 3, 4, 6].map((v) => DropdownMenuItem(value: v, child: Text('$v SKS'))).toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => sks = val);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: grade,
                        decoration: InputDecoration(
                          labelText: 'Target Grade',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: CourseSimulationItem.gradeScale.keys.map((g) {
                          final point = CourseSimulationItem.gradeScale[g]!;
                          final desc = CourseSimulationItem.gradeDescriptions[g] ?? '';
                          return DropdownMenuItem(
                            value: g,
                            child: Text('$g (${point.toStringAsFixed(2)}) - $desc', style: const TextStyle(fontSize: 12)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => grade = val);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4F46E5), foregroundColor: Colors.white),
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty) {
                  setState(() {
                    _simulatedCourses.add(
                      CourseSimulationItem(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        courseName: nameCtrl.text.trim(),
                        sks: sks,
                        grade: grade,
                      ),
                    );
                  });
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
  }

  void _saveSimulationAsSemester() {
    int nextSemester = _records.isEmpty ? 1 : _records.last.semesterNumber + 1;
    final ips = _simulatedIps;
    final sks = _simulatedTotalSks;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Simpan ke Riwayat?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Text(
          'Hasil simulasi ini (IPS $ips • $sks SKS) akan disimpan sebagai Semester $nextSemester pada riwayat nilai Anda.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4F46E5), foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              final record = SemesterGpaRecord(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                semesterNumber: nextSemester,
                ips: ips,
                sks: sks,
                note: 'Hasil Simulasi',
              );
              await GpaService.saveRecord(_currentNim, record);
              _loadRecords();
              _tabController.animateTo(0);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('✅ Semester $nextSemester berhasil disimpan ke riwayat!'),
                    backgroundColor: const Color(0xFF16A34A),
                  ),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cgpa = GpaService.calculateCgpa(_records);
    final totalSks = GpaService.calculateTotalSks(_records);
    final predicate = GpaService.getPredicate(cgpa);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: const Text(
          'Kalkulator & Riwayat IPK',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
        ),
        actions: [
          if (_records.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: Color(0xFF94A3B8), size: 22),
              tooltip: 'Kosongkan Riwayat Semester',
              onPressed: _confirmResetAllRecords,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF4F46E5),
          unselectedLabelColor: const Color(0xFF64748B),
          indicatorColor: const Color(0xFF4F46E5),
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(icon: Icon(Icons.history_edu_rounded, size: 20), text: 'Riwayat IPS'),
            Tab(icon: Icon(Icons.calculate_rounded, size: 20), text: 'Simulasi Nilai'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Top Cumulative GPA Display Banner
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3730A3), Color(0xFF4F46E5), Color(0xFF7C3AED)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4F46E5).withValues(alpha: 0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.school_rounded, color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Indeks Prestasi Kumulatif',
                                style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _records.isEmpty ? 'Belum Ada Data' : '${_records.length} Semester',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            cgpa.toStringAsFixed(2),
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '/ 4.00',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white70),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          predicate,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Divider(color: Colors.white24, height: 1),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              Text(
                                '$totalSks SKS',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const Text('Total SKS Ditempuh', style: TextStyle(color: Colors.white60, fontSize: 10)),
                            ],
                          ),
                          Container(width: 1, height: 24, color: Colors.white24),
                          Column(
                            children: [
                              Text(
                                '${_records.length} Semester',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const Text('Semester Terdata', style: TextStyle(color: Colors.white60, fontSize: 10)),
                            ],
                          ),
                          Container(width: 1, height: 24, color: Colors.white24),
                          Column(
                            children: [
                              Text(
                                (144 - totalSks).clamp(0, 144).toString(),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const Text('Sisa SKS ke S1 (144)', style: TextStyle(color: Colors.white60, fontSize: 10)),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Tab Content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // TAB 1: RIWAYAT IPS
                      _buildHistoryTab(),

                      // TAB 2: SIMULASI NILAI
                      _buildSimulationTab(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildHistoryTab() {
    if (_records.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(color: Color(0xFFEEF2FF), shape: BoxShape.circle),
                child: const Icon(Icons.bookmark_outline_rounded, size: 40, color: Color(0xFF4F46E5)),
              ),
              const SizedBox(height: 16),
              const Text(
                'Belum Ada Riwayat Semester',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 6),
              const Text(
                'Mulai simpan IPS semester yang sudah Anda selesaikan untuk memantau perkembangan IPK.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.4),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _showAddEditSemesterDialog(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah Semester 1'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditSemesterDialog(),
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Semester', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
        itemCount: _records.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final record = _records[index];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 6, offset: const Offset(0, 2)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      'S${record.semesterNumber}',
                      style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF4F46E5), fontSize: 15),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Semester ${record.semesterNumber}',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                          ),
                          if (record.note != null && record.note!.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '• ${record.note!}',
                                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${record.sks} SKS • Mutu: ${record.totalPoints.toStringAsFixed(1)}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'IPS ${record.ips.toStringAsFixed(2)}',
                        style: const TextStyle(color: Color(0xFF047857), fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, size: 20, color: Color(0xFF94A3B8)),
                  onSelected: (choice) {
                    if (choice == 'edit') {
                      _showAddEditSemesterDialog(existing: record);
                    } else if (choice == 'delete') {
                      _confirmDeleteRecord(record);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 16), SizedBox(width: 8), Text('Edit')])),
                    const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 16, color: Colors.red), SizedBox(width: 8), Text('Hapus', style: TextStyle(color: Colors.red))])),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSimulationTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
      children: [
        // Simulation Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_graph_rounded, color: Color(0xFF16A34A), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Prediksi Hasil Semester Ini',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF166534)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        _simulatedIps.toStringAsFixed(2),
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF16A34A)),
                      ),
                      const Text('Estimasi IPS', style: TextStyle(fontSize: 11, color: Color(0xFF15803D), fontWeight: FontWeight.w600)),
                    ],
                  ),
                  Container(width: 1, height: 32, color: const Color(0xFFBBF7D0)),
                  Column(
                    children: [
                      Text(
                        '$_simulatedTotalSks SKS',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF166534)),
                      ),
                      const Text('Total SKS', style: TextStyle(fontSize: 11, color: Color(0xFF15803D))),
                    ],
                  ),
                  Container(width: 1, height: 32, color: const Color(0xFFBBF7D0)),
                  Column(
                    children: [
                      Text(
                        _projectedCgpa.toStringAsFixed(2),
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF4F46E5)),
                      ),
                      const Text('Proyeksi IPK Baru', style: TextStyle(fontSize: 11, color: Color(0xFF4F46E5), fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _simulatedCourses.isEmpty ? null : _saveSimulationAsSemester,
                  icon: const Icon(Icons.bookmark_add_rounded, size: 16),
                  label: const Text('Simpan Hasil Ini ke Riwayat Semester'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                _simulatedCourses.isEmpty
                    ? 'Mata Kuliah Simulasi'
                    : 'Mata Kuliah (${_simulatedCourses.length})',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tombol Tarik Matkul Semester
                Tooltip(
                  message: 'Tarik Matkul Semester Ini',
                  child: InkWell(
                    onTap: _isLoadingSimulatedCourses ? null : () => _fetchCurrentSemesterCourses(showSnackBar: true),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: _isLoadingSimulatedCourses
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF4F46E5)))
                          : const Icon(Icons.sync_rounded, size: 18, color: Color(0xFF4F46E5)),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // Tombol Tambah Manual
                InkWell(
                  onTap: _showAddSimulatedCourseDialog,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 16, color: Color(0xFF4F46E5)),
                        SizedBox(width: 2),
                        Text(
                          'Tambah',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF4F46E5)),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_simulatedCourses.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  // Tombol Kosongkan
                  Tooltip(
                    message: 'Kosongkan Daftar',
                    child: InkWell(
                      onTap: () {
                        setState(() => _simulatedCourses.clear());
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFE11D48)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),

        if (_simulatedCourses.isEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.school_outlined, size: 26, color: Color(0xFF4F46E5)),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Belum Ada Mata Kuliah',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tarik otomatis mata kuliah yang sedang diambil semester ini atau tambahkan secara manual untuk simulasi target nilai.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.4),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _isLoadingSimulatedCourses ? null : () => _fetchCurrentSemesterCourses(showSnackBar: true),
                      icon: _isLoadingSimulatedCourses
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.sync_rounded, size: 16),
                      label: const Text('Tarik Matkul Semester Ini'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _showAddSimulatedCourseDialog,
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Input Manual'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4F46E5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          ..._simulatedCourses.asMap().entries.map((entry) {
          final index = entry.key;
          final course = entry.value;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.courseName,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${course.sks} SKS • Mutu: ${course.totalPoints.toStringAsFixed(1)} • ${CourseSimulationItem.gradeDescriptions[course.grade] ?? ""}',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                // Grade Dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: CourseSimulationItem.gradeScale.containsKey(course.grade) ? course.grade : 'A',
                      items: CourseSimulationItem.gradeScale.keys.map((g) {
                        final point = CourseSimulationItem.gradeScale[g]!;
                        return DropdownMenuItem(
                          value: g,
                          child: Text(
                            '$g (${point.toStringAsFixed(1)})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            course.grade = val;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF94A3B8)),
                  onPressed: () {
                    setState(() {
                      _simulatedCourses.removeAt(index);
                    });
                  },
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
