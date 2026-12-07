import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/course_model.dart';
import '../models/attendance_model.dart';
import '../models/material_model.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../services/utb_sync_service.dart';
import '../services/notification_service.dart';
import '../widgets/calendar_helper.dart';
import '../widgets/course_materials_sheet.dart';
import 'connect_utb_webview.dart';
import 'home_screen.dart';

class ScheduleScreen extends StatefulWidget {
  final String? initialDay;

  const ScheduleScreen({super.key, this.initialDay});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late Future<List<CourseModel>> _coursesFuture;
  late Future<List<CourseAttendance>> _attendanceFuture;
  late Future<List<CourseMaterial>> _materialsFuture;
  List<CourseMaterial> _allMaterials = [];
  late String _selectedDay;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  String _materialSearchQuery = '';
  String _selectedMaterialCourse = 'Semua';
  final TextEditingController _materialSearchController = TextEditingController();
  final Set<int> _downloadingMaterialIds = {};
  int _selectedTabIndex = 0; // 0 = Jadwal Kuliah, 1 = Materi Kuliah, 2 = Rekap Presensi

  static const List<String> _daysOfWeek = [
    'Semua',
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDay = widget.initialDay ?? _getTodayIndonesianName();
    HomeScreen.refreshNotifier.addListener(_onRefresh);
    _loadCourses();
    _loadAttendance();
    _loadMaterials();
  }

  void _onRefresh() {
    if (mounted) {
      setState(() {
        _loadCourses();
        _loadAttendance();
        _loadMaterials();
      });
    }
  }

  void _loadAttendance() {
    final user = AuthService.currentUser;
    if (user != null) {
      _attendanceFuture = UtbSyncService.getAttendanceForStudent(user.nim, user.utbCookie);
    } else {
      _attendanceFuture = Future.value([]);
    }
  }

  void _loadMaterials() {
    final user = AuthService.currentUser;
    if (user != null) {
      _materialsFuture = UtbSyncService.getMaterialsForStudent(user.nim, user.utbCookie).then((list) {
        if (mounted) {
          setState(() {
            _allMaterials = list;
          });
        }
        return list;
      });
    } else {
      _materialsFuture = Future.value([]);
    }
  }

  @override
  void dispose() {
    HomeScreen.refreshNotifier.removeListener(_onRefresh);
    _searchController.dispose();
    _materialSearchController.dispose();
    super.dispose();
  }

  static String _getTodayIndonesianName() {
    final weekday = DateTime.now().weekday;
    switch (weekday) {
      case DateTime.monday:
        return 'Senin';
      case DateTime.tuesday:
        return 'Selasa';
      case DateTime.wednesday:
        return 'Rabu';
      case DateTime.thursday:
        return 'Kamis';
      case DateTime.friday:
        return 'Jumat';
      case DateTime.saturday:
        return 'Sabtu';
      default:
        return 'Semua';
    }
  }

  void _loadCourses() {
    final nim = AuthService.currentUser?.nim ?? '';
    _coursesFuture = SupabaseService.fetchCoursesForStudent(nim);
  }

  // Format jam dari "08:00:00 - 10:00:00" menjadi "08:00 - 10:00 WIB"
  String _formatClassTime(String? timeStr) {
    if (timeStr == null || timeStr.trim().isEmpty) return 'Waktu belum diatur';
    final parts = timeStr.split('-');
    if (parts.length == 2) {
      final start = parts[0].trim();
      final end = parts[1].trim();
      final cleanStart = start.length >= 5 ? start.substring(0, 5) : start;
      final cleanEnd = end.length >= 5 ? end.substring(0, 5) : end;
      return '$cleanStart - $cleanEnd WIB';
    }
    return '$timeStr WIB';
  }

  // Parse waktu mulai untuk pengurutan kronologis (jam 08:00 sebelum 16:00)
  int _parseStartTime(String? classTime) {
    if (classTime == null || classTime.trim().isEmpty) return 999999;
    try {
      final startPart = classTime.split('-')[0].trim();
      final digits = startPart.replaceAll(':', '');
      return int.tryParse(digits) ?? 999999;
    } catch (_) {
      return 999999;
    }
  }

  // Cek apakah mata kuliah sedang berlangsung sekarang
  String _getClassStatus(CourseModel course) {
    final today = _getTodayIndonesianName();
    if (course.dayName?.toLowerCase() != today.toLowerCase()) {
      return '';
    }

    final timeStr = course.classTime ?? '';
    final parts = timeStr.split('-');
    if (parts.length != 2) return 'Hari Ini';

    try {
      final now = DateTime.now();
      final startParts = parts[0].trim().split(':');
      final endParts = parts[1].trim().split(':');

      final startHour = int.parse(startParts[0]);
      final startMin = int.parse(startParts[1]);
      final endHour = int.parse(endParts[0]);
      final endMin = int.parse(endParts[1]);

      final startTime = DateTime(now.year, now.month, now.day, startHour, startMin);
      final endTime = DateTime(now.year, now.month, now.day, endHour, endMin);

      if (now.isAfter(startTime) && now.isBefore(endTime)) {
        return 'SEDANG BERLANGSUNG';
      } else if (now.isBefore(startTime)) {
        return 'AKAN DATANG';
      } else {
        return 'SELESAI HARI INI';
      }
    } catch (_) {
      return 'Hari Ini';
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayName = _getTodayIndonesianName();
    final nowFormatted = DateFormat('EEEE, d MMMM y', 'id_ID').format(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Text(
          _selectedTabIndex == 0 ? 'Jadwal Kuliah Mingguan' : 'Rekap Presensi Kuliah',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF4F46E5)),
            tooltip: _selectedTabIndex == 0
                ? 'Perbarui Jadwal'
                : (_selectedTabIndex == 1 ? 'Perbarui Materi' : 'Perbarui Presensi'),
            onPressed: () {
              setState(() {
                if (_selectedTabIndex == 0) {
                  _loadCourses();
                } else if (_selectedTabIndex == 1) {
                  _loadMaterials();
                } else {
                  _loadAttendance();
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Segmented Tab Switcher (Jadwal | Materi | Presensi)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedTabIndex = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _selectedTabIndex == 0 ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _selectedTabIndex == 0
                              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.calendar_month_rounded,
                              size: 15,
                              color: _selectedTabIndex == 0 ? const Color(0xFF4F46E5) : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Jadwal',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: _selectedTabIndex == 0 ? FontWeight.w800 : FontWeight.w600,
                                color: _selectedTabIndex == 0 ? const Color(0xFF4F46E5) : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedTabIndex = 1);
                        _loadMaterials();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _selectedTabIndex == 1 ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _selectedTabIndex == 1
                              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 15,
                              color: _selectedTabIndex == 1 ? const Color(0xFF0D9488) : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Materi',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: _selectedTabIndex == 1 ? FontWeight.w800 : FontWeight.w600,
                                color: _selectedTabIndex == 1 ? const Color(0xFF0D9488) : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedTabIndex = 2);
                        _loadAttendance();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _selectedTabIndex == 2 ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _selectedTabIndex == 2
                              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.fact_check_rounded,
                              size: 15,
                              color: _selectedTabIndex == 2 ? const Color(0xFF10B981) : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Presensi',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: _selectedTabIndex == 2 ? FontWeight.w800 : FontWeight.w600,
                                color: _selectedTabIndex == 2 ? const Color(0xFF10B981) : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_selectedTabIndex == 0) ...[
            // Header Banner: Info Hari Ini
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 14, color: Color(0xFF64748B)),
                        const SizedBox(width: 6),
                        Text(
                          nowFormatted,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Hari Ini: $todayName',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF4F46E5)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Cari mata kuliah, dosen, atau ruangan...',
                    hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF94A3B8)),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16, color: Color(0xFF94A3B8)),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                ),
              ],
            ),
          ),

          // Day Selector Tabs / Chips (Zero Overflow Custom Pills)
          Container(
            height: 48,
            color: Colors.white,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _daysOfWeek.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final day = _daysOfWeek[index];
                final isSelected = _selectedDay == day;
                final isToday = day == todayName;

                return InkWell(
                  onTap: () => setState(() => _selectedDay = day),
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF4F46E5)
                          : (isToday ? const Color(0xFFF0FDF4) : const Color(0xFFF1F5F9)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF4F46E5)
                            : (isToday ? const Color(0xFFBBF7D0) : Colors.transparent),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSelected) ...[
                          const Icon(Icons.check, size: 13, color: Colors.white),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          day,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : (isToday ? const Color(0xFF166534) : const Color(0xFF475569)),
                          ),
                        ),
                        if (isToday && day != 'Semua' && !isSelected) ...[
                          const SizedBox(width: 4),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(color: Color(0xFF16A34A), shape: BoxShape.circle),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // Course List View
          Expanded(
            child: FutureBuilder<List<CourseModel>>(
              future: _coursesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline_rounded, size: 40, color: Colors.red),
                        const SizedBox(height: 10),
                        const Text('Gagal memuat jadwal kuliah'),
                        const SizedBox(height: 12),
                        ElevatedButton(onPressed: _loadCourses, child: const Text('Coba Lagi')),
                      ],
                    ),
                  );
                }

                final allCourses = snapshot.data ?? [];

                if (allCourses.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: const BoxDecoration(
                              color: Color(0xFFEFF6FF),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.school_outlined, size: 48, color: Color(0xFF2563EB)),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Jadwal Kuliah Belum Terhubung',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Jadwal diambil otomatis dari akun E-Learning UTB resmi Anda. Sambungkan akun sekali agar jadwal kelas Anda ditarik langsung.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.5),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () async {
                              final res = await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const ConnectUtbWebview()),
                              );
                              if (res == true) _loadCourses();
                            },
                            icon: const Icon(Icons.open_in_browser_rounded, size: 16),
                            label: const Text('Sambungkan E-Learning Sekarang'),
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

                // Filter berdasarkan hari & pencarian
                final filteredCourses = allCourses.where((c) {
                  // Filter hari
                  if (_selectedDay != 'Semua') {
                    if (c.dayName?.toLowerCase() != _selectedDay.toLowerCase()) {
                      return false;
                    }
                  }

                  // Filter pencarian
                  if (_searchQuery.isNotEmpty) {
                    final query = _searchQuery;
                    final matchName = c.courseName.toLowerCase().contains(query);
                    final matchLecturer = (c.lecturerName ?? '').toLowerCase().contains(query);
                    final matchRoom = (c.roomName ?? '').toLowerCase().contains(query);
                    final matchCode = (c.courseCode ?? '').toLowerCase().contains(query);
                    return matchName || matchLecturer || matchRoom || matchCode;
                  }

                  return true;
                }).toList();

                // Urutkan jadwal secara kronologis berdasarkan jam mulai perkuliahan (pagi -> sore)
                filteredCourses.sort((a, b) {
                  return _parseStartTime(a.classTime).compareTo(_parseStartTime(b.classTime));
                });

                if (filteredCourses.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: const BoxDecoration(
                              color: Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.event_busy_rounded, size: 44, color: Color(0xFF94A3B8)),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _selectedDay == 'Semua'
                                ? 'Tidak ada mata kuliah yang cocok'
                                : 'Tidak ada jadwal kuliah hari $_selectedDay',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _selectedDay == todayName
                                ? 'Hari ini Anda bebas kelas! 🎉 Manfaatkan untuk istirahat atau mencicil tugas.'
                                : 'Silakan pilih hari lain atau gunakan tombol perbarui di atas.',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.4),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                  itemCount: filteredCourses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final course = filteredCourses[index];
                    return _buildCourseCard(course);
                  },
                );
              },
            ),
          ),
          ] else if (_selectedTabIndex == 1) ...[
            Expanded(child: _buildMaterialsView()),
          ] else ...[
            Expanded(child: _buildAttendanceView()),
          ],
        ],
      ),
    );
  }

  Widget _buildCourseCard(CourseModel course) {
    final status = _getClassStatus(course);
    final isOngoing = status == 'SEDANG BERLANGSUNG';
    final isUpcoming = status == 'AKAN DATANG';
    final isOnline = course.roomName?.toLowerCase().contains('online') == true;

    Color cardBorder = const Color(0xFFE2E8F0);
    Color statusBg = const Color(0xFFF1F5F9);
    Color statusText = const Color(0xFF64748B);

    if (isOngoing) {
      cardBorder = const Color(0xFF10B981);
      statusBg = const Color(0xFFD1FAE5);
      statusText = const Color(0xFF047857);
    } else if (isUpcoming) {
      cardBorder = const Color(0xFF6366F1);
      statusBg = const Color(0xFFEEF2FF);
      statusText = const Color(0xFF4338CA);
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorder, width: isOngoing ? 1.5 : 1.0),
        boxShadow: [
          BoxShadow(
            color: isOngoing ? const Color(0xFF10B981).withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Bar Card: Code, Day, Room, Status
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    if (course.courseCode != null && course.courseCode!.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          course.courseCode!,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        course.dayName ?? '-',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF4F46E5)),
                      ),
                    ),
                  ],
                ),
                if (status.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(6)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isOngoing) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          status,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: statusText),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Course Name & Lecturer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.courseName,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.person_outline_rounded, size: 14, color: Color(0xFF64748B)),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        course.lecturerName ?? 'Dosen Pengampu',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Time & Room Badges
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time_rounded, size: 14, color: Color(0xFF4F46E5)),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _formatClassTime(course.classTime),
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: isOnline ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isOnline ? const Color(0xFFBFDBFE) : const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            Icon(isOnline ? Icons.videocam_outlined : Icons.location_on_outlined, size: 14, color: isOnline ? const Color(0xFF2563EB) : const Color(0xFFD97706)),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                isOnline ? 'Kuliah Online' : 'Ruang ${course.roomName ?? "-"}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isOnline ? const Color(0xFF1D4ED8) : const Color(0xFF92400E),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Bottom Action Buttons: Pengingat Notifikasi, Google Calendar & Materi
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      final success = await NotificationService.scheduleCourseReminder(course);
                      if (mounted && success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('🔔 Pengingat disetel untuk ${course.courseName} (${course.dayName})'),
                            backgroundColor: const Color(0xFF16A34A),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.alarm_add_rounded, size: 14, color: Color(0xFF4F46E5)),
                    label: const Text(
                      'Ingatkan',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF4F46E5)),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      backgroundColor: const Color(0xFFEEF2FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => CalendarHelper.addCourseToGoogleCalendar(course),
                    icon: const Icon(Icons.event_available_rounded, size: 14, color: Color(0xFF2563EB)),
                    label: const Text(
                      'Kalender',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      backgroundColor: const Color(0xFFEFF6FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      CourseMaterialsSheet.show(
                        context,
                        courseName: course.courseName,
                        courseCode: course.courseCode,
                        allMaterials: _allMaterials,
                      );
                    },
                    icon: const Icon(Icons.folder_shared_rounded, size: 14, color: Color(0xFF0D9488)),
                    label: const Text(
                      'Materi',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0D9488)),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      backgroundColor: const Color(0xFFCCFBF1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaterialsView() {
    return FutureBuilder<List<CourseMaterial>>(
      future: _materialsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final materials = snapshot.data ?? [];
        if (materials.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF0FDFA),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.menu_book_rounded, size: 48, color: Color(0xFF0D9488)),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Belum Ada Materi Perkuliahan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Materi perkuliahan (PDF, PPT, link modul) ditarik langsung dari sistem E-Learning UTB. Pastikan akun E-Learning Anda tersambung.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.5),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        // Ambil nama matkul unik untuk tombol filter horizontal
        final Set<String> coursesSet = {};
        for (final m in materials) {
          if (m.courseName.isNotEmpty) {
            coursesSet.add(m.courseName);
          }
        }
        final courseOptions = ['Semua', ...coursesSet.toList()..sort()];

        // Filter berdasarkan mata kuliah terpilih & kata kunci pencarian
        final filtered = materials.where((m) {
          if (_selectedMaterialCourse != 'Semua' && m.courseName != _selectedMaterialCourse) {
            return false;
          }
          if (_materialSearchQuery.isNotEmpty) {
            final q = _materialSearchQuery.toLowerCase();
            final matchTitle = m.title.toLowerCase().contains(q);
            final matchCourse = m.courseName.toLowerCase().contains(q);
            final matchLec = m.lecturerName.toLowerCase().contains(q);
            final matchDesc = m.description.toLowerCase().contains(q);
            return matchTitle || matchCourse || matchLec || matchDesc;
          }
          return true;
        }).toList();

        // Urutkan berdasarkan nama matkul lalu sesi (pertemuan)
        filtered.sort((a, b) {
          final cComp = a.courseName.compareTo(b.courseName);
          if (cComp != 0) return cComp;
          final sA = int.tryParse(a.session) ?? 999;
          final sB = int.tryParse(b.session) ?? 999;
          return sA.compareTo(sB);
        });

        return Column(
          children: [
            // Search Bar
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: TextField(
                controller: _materialSearchController,
                onChanged: (val) => setState(() => _materialSearchQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: 'Cari materi, modul, atau mata kuliah...',
                  hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
                  suffixIcon: _materialSearchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _materialSearchController.clear();
                            setState(() => _materialSearchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                ),
              ),
            ),

            // Horizontal Course Filter Chips
            Container(
              height: 44,
              color: Colors.white,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                itemCount: courseOptions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final opt = courseOptions[index];
                  final isSelected = _selectedMaterialCourse == opt;
                  return InkWell(
                    onTap: () => setState(() => _selectedMaterialCourse = opt),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF0D9488) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        opt,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected ? Colors.white : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Stats Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: const Color(0xFFF8FAFC),
              child: Row(
                children: [
                  const Icon(Icons.folder_copy_rounded, size: 16, color: Color(0xFF0D9488)),
                  const SizedBox(width: 8),
                  Text(
                    'Menampilkan ${filtered.length} dari ${materials.length} materi dosen',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                  ),
                ],
              ),
            ),

            // Material List
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off_rounded, size: 40, color: Color(0xFF94A3B8)),
                            SizedBox(height: 12),
                            Text(
                              'Tidak ada materi yang sesuai filter pencarian',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final mat = filtered[index];
                        final isLoading = _downloadingMaterialIds.contains(mat.studyId);
                        return _buildMaterialCard(mat, isLoading);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMaterialCard(CourseMaterial mat, bool isLoading) {
    Color extBg;
    Color extColor;
    IconData extIcon;
    String extLabel;

    if (mat.isLink) {
      extBg = const Color(0xFFECFDF5);
      extColor = const Color(0xFF059669);
      extIcon = Icons.link_rounded;
      extLabel = 'LINK';
    } else {
      switch (mat.fileExtension.toLowerCase()) {
        case 'pdf':
          extBg = const Color(0xFFFEF2F2);
          extColor = const Color(0xFFDC2626);
          extIcon = Icons.picture_as_pdf_rounded;
          extLabel = 'PDF';
          break;
        case 'ppt':
        case 'pptx':
          extBg = const Color(0xFFFFF7ED);
          extColor = const Color(0xFFEA580C);
          extIcon = Icons.slideshow_rounded;
          extLabel = mat.fileExtension.toUpperCase();
          break;
        case 'doc':
        case 'docx':
          extBg = const Color(0xFFEFF6FF);
          extColor = const Color(0xFF2563EB);
          extIcon = Icons.description_rounded;
          extLabel = mat.fileExtension.toUpperCase();
          break;
        default:
          extBg = const Color(0xFFF1F5F9);
          extColor = const Color(0xFF475569);
          extIcon = Icons.insert_drive_file_rounded;
          extLabel = mat.fileExtension.isEmpty ? 'FILE' : mat.fileExtension.toUpperCase();
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    mat.courseName,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: extBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(extIcon, size: 12, color: extColor),
                    const SizedBox(width: 4),
                    Text(
                      extLabel,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: extColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  'Sesi ${mat.session}',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF4F46E5)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  mat.title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                ),
              ),
            ],
          ),
          if (mat.description.isNotEmpty && mat.description != mat.title) ...[
            const SizedBox(height: 4),
            Text(
              mat.description,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.person_outline_rounded, size: 14, color: Color(0xFF94A3B8)),
                  const SizedBox(width: 4),
                  Text(
                    mat.lecturerName,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              FilledButton.tonalIcon(
                onPressed: isLoading
                    ? null
                    : () async {
                        setState(() => _downloadingMaterialIds.add(mat.studyId));
                        try {
                          final cookie = AuthService.currentUser?.utbCookie;
                          await UtbSyncService.openOrDownloadMaterial(
                            context: context,
                            material: mat,
                            cookie: cookie,
                          );
                        } finally {
                          if (mounted) {
                            setState(() => _downloadingMaterialIds.remove(mat.studyId));
                          }
                        }
                      },
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  backgroundColor: mat.isLink ? const Color(0xFFECFDF5) : const Color(0xFFEEF2FF),
                  foregroundColor: mat.isLink ? const Color(0xFF059669) : const Color(0xFF4F46E5),
                ),
                icon: isLoading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        mat.isLink ? Icons.open_in_new_rounded : Icons.download_rounded,
                        size: 14,
                      ),
                label: Text(
                  mat.isLink ? 'Buka Link' : 'Buka Materi',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceView() {
    return FutureBuilder<List<CourseAttendance>>(
      future: _attendanceFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final attendances = snapshot.data ?? [];

        if (attendances.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF0FDF4),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.fact_check_outlined, size: 48, color: Color(0xFF16A34A)),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Belum Ada Rekap Presensi',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Rekap presensi ditarik otomatis dari akun E-Learning UTB Anda. Sambungkan atau perbarui sesi E-Learning untuk menyinkronkan data kehadiran.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.5),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final res = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ConnectUtbWebview()),
                      );
                      if (res == true) {
                        setState(() {
                          _loadAttendance();
                        });
                      }
                    },
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: const Text('Sinkronkan Presensi E-Learning'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Hitung statistik rata-rata kehadiran
        int totalP = 0;
        int totalC = 0;
        bool allSafe = true;

        for (final ca in attendances) {
          totalP += ca.totalPresent;
          totalC += ca.totalConducted;
          if (!ca.isSafeForUAS) {
            allSafe = false;
          }
        }

        final avgPct = totalC > 0 ? (totalP / totalC) * 100 : 100.0;

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {
              _loadAttendance();
            });
            await _attendanceFuture;
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              // Summary Banner
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF065F46), Color(0xFF047857)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF059669).withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rekapitulasi Kehadiran',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Semester Berjalan • UTB Bandung',
                              style: TextStyle(fontSize: 11, color: Color(0xFFA7F3D0)),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${avgPct.toStringAsFixed(1)}%',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            allSafe ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                            size: 16,
                            color: allSafe ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              allSafe
                                  ? 'Seluruh mata kuliah memenuhi syarat UAS (≥ 75%). Pertahankan!'
                                  : 'Perhatian: Ada mata kuliah dengan kehadiran di bawah 75%.',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: allSafe ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Legend Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _AttendanceLegendItem(color: Color(0xFF10B981), icon: Icons.check, label: 'Hadir'),
                    _AttendanceLegendItem(color: Color(0xFFEF4444), icon: Icons.close, label: 'Alpa'),
                    _AttendanceLegendItem(color: Color(0xFF2563EB), text: '+', label: 'Sakit'),
                    _AttendanceLegendItem(color: Color(0xFFF59E0B), text: 'i', label: 'Izin'),
                    _AttendanceLegendItem(color: Color(0xFF94A3B8), text: '-', label: 'Belum'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // List of Courses
              ...attendances.map((ca) => _buildCourseAttendanceCard(ca)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCourseAttendanceCard(CourseAttendance ca) {
    final pct = ca.attendancePercentage;
    final isSafe = ca.isSafeForUAS;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Course name & percentage
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  ca.courseName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSafe ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSafe ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSafe ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                      size: 13,
                      color: isSafe ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${pct.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isSafe ? const Color(0xFF047857) : const Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Subtitle info
          Row(
            children: [
              Text(
                'Kehadiran: ${ca.totalPresent} dari ${ca.totalConducted} Pertemuan',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
              ),
              const Spacer(),
              Text(
                isSafe ? 'Aman UAS' : 'Kurang dari 75%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isSafe ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ca.totalConducted > 0 ? (ca.totalPresent / ca.totalConducted) : 1.0,
              backgroundColor: const Color(0xFFF1F5F9),
              color: isSafe ? const Color(0xFF10B981) : const Color(0xFFEF4444),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 14),

          // Matrix Pertemuan (1 - 16 / UTS / UAS)
          Wrap(
            spacing: 6,
            runSpacing: 8,
            children: ca.sessions.map((session) {
              Color boxColor;
              Widget iconOrText;

              if (session.isPresent) {
                boxColor = const Color(0xFF10B981);
                iconOrText = const Icon(Icons.check, size: 12, color: Colors.white);
              } else if (session.isAbsent) {
                boxColor = const Color(0xFFEF4444);
                iconOrText = const Icon(Icons.close, size: 12, color: Colors.white);
              } else if (session.isSick) {
                boxColor = const Color(0xFF2563EB);
                iconOrText = const Text('+', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12));
              } else if (session.isPermitted) {
                boxColor = const Color(0xFFF59E0B);
                iconOrText = const Text('i', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12));
              } else {
                boxColor = const Color(0xFFE2E8F0);
                iconOrText = const Text('-', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold, fontSize: 12));
              }

              return Tooltip(
                message: 'Pertemuan ${session.sessionName}: ${session.label}',
                child: Container(
                  width: 32,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        session.sessionName,
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF475569),
                        ),
                        maxLines: 1,
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: boxColor,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: iconOrText,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _AttendanceLegendItem extends StatelessWidget {
  final Color color;
  final IconData? icon;
  final String? text;
  final String label;

  const _AttendanceLegendItem({
    required this.color,
    this.icon,
    this.text,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: icon != null
              ? Icon(icon, size: 10, color: Colors.white)
              : Text(
                  text ?? '',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
        ),
      ],
    );
  }
}
