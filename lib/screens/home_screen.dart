import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';
import '../models/course_model.dart';
import '../services/supabase_service.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';
import '../services/utb_sync_service.dart';
import '../widgets/hero_banner.dart';
import '../widgets/course_carousel.dart';
import '../widgets/task_card.dart';
import '../widgets/gpa_home_card.dart';
import '../widgets/user_avatar.dart';
import 'guide_screen.dart';
import 'connect_utb_webview.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  /// Trigger global untuk memperbarui Beranda seketika tanpa perlu restart
  static final ValueNotifier<int> refreshNotifier = ValueNotifier<int>(0);

  static void triggerRefresh() {
    refreshNotifier.value++;
  }

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late Future<List<TaskModel>> _tasksFuture;
  late Future<List<CourseModel>> _coursesFuture;
  String _selectedFilter = 'ATTENTION';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  int _refreshKey = 0;
  bool _isAutoSyncing = false;
  bool _showAuthWarningBanner = false;
  int? _avatarTimestamp;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HomeScreen.refreshNotifier.addListener(_onExternalRefresh);
    AuthService.profileNotifier.addListener(_onProfileUpdated);
    _loadData();
    _loadAvatarTimestamp();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndAutoSync();
    });
  }

  void _onProfileUpdated() {
    if (mounted) {
      _loadAvatarTimestamp();
      setState(() {});
    }
  }

  Future<void> _loadAvatarTimestamp() async {
    final user = AuthService.currentUser;
    if (user != null) {
      final ts = await AuthService.getAvatarTimestamp(user.nim);
      if (mounted) {
        setState(() {
          _avatarTimestamp = ts;
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Ketika mahasiswa kembali ke aplikasi, reload data dan cek sinkronisasi
      reload();
      _checkAndAutoSync();
    }
  }

  void _onExternalRefresh() {
    if (mounted) {
      setState(() {
        _showAuthWarningBanner = false;
      });
      reload();
    }
  }

  void reload() {
    setState(() {
      _showAuthWarningBanner = false;
      _refreshKey++;
      _loadData();
    });
  }

  Future<void> _checkAndAutoSync() async {
    if (_isAutoSyncing) return;
    final user = AuthService.currentUser;
    if (user == null) return;

    _isAutoSyncing = true;
    try {
      final cookie = user.utbCookie ?? '';
      if (cookie.isEmpty) {
        if (mounted) setState(() => _showAuthWarningBanner = true);
        return;
      }

      final status = await UtbSyncService.syncForStudent(nim: user.nim, cookie: cookie);
      if (status == SyncStatus.success) {
        if (mounted) {
          setState(() {
            _showAuthWarningBanner = false;
            _refreshKey++;
            _loadData();
          });
        }
      } else if (status == SyncStatus.authExpired) {
        // Sesi kedaluwarsa karena aktif di laptop/browser lain
        // Tampilkan banner peringatan halus di atas beranda agar pengguna bisa klik "Perbarui"
        if (mounted) setState(() => _showAuthWarningBanner = true);
      }
    } catch (_) {
    } finally {
      _isAutoSyncing = false;
    }
  }

  void _loadData() {
    final user = AuthService.currentUser;
    final nim = user?.nim ?? '';

    _tasksFuture = SupabaseService.fetchTasksForStudent(nim).then((tasks) {
      NotificationService.scheduleTaskReminders(tasks);
      return tasks;
    });
    _coursesFuture = SupabaseService.fetchCoursesForStudent(nim);
  }

  Future<void> _refresh() async {
    final user = AuthService.currentUser;
    SyncStatus status = SyncStatus.success;
    if (user != null && user.utbCookie != null && user.utbCookie!.isNotEmpty) {
      try {
        status = await UtbSyncService.syncForStudent(nim: user.nim, cookie: user.utbCookie!);
      } catch (_) {
        status = SyncStatus.networkError;
      }
    }

    setState(() {
      _refreshKey++;
      _loadData();
    });
    await Future.wait([_tasksFuture, _coursesFuture]);

    if (status == SyncStatus.authExpired && mounted) {
      setState(() => _showAuthWarningBanner = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sesi E-Learning kedaluwarsa (aktif di laptop). Data lokal tetap aman.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFE11D48),
          action: SnackBarAction(
            label: 'Perbarui',
            textColor: Colors.white,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ConnectUtbWebview()),
              ).then((res) {
                if (res == true && mounted) {
                  setState(() => _showAuthWarningBanner = false);
                  HomeScreen.triggerRefresh();
                }
              });
            },
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    } else if (status == SyncStatus.success && mounted) {
      setState(() => _showAuthWarningBanner = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HomeScreen.refreshNotifier.removeListener(_onExternalRefresh);
    AuthService.profileNotifier.removeListener(_onProfileUpdated);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final formattedDate = DateFormat('EEEE, d MMMM y', 'id_ID').format(now);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFF4F46E5),
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              // Top Header Bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          UserAvatar(
                            nim: AuthService.currentUser?.nim ?? '',
                            name: AuthService.currentUser?.name ?? 'Mahasiswa',
                            radius: 23,
                            isAdmin: AuthService.currentUser?.isAdmin == true,
                            timestamp: _avatarTimestamp,
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    AuthService.currentUser?.name ?? 'Mahasiswa UTB',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text('👋', style: TextStyle(fontSize: 14)),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                (AuthService.currentUser?.className?.isNotEmpty == true)
                                    ? '${AuthService.currentUser!.className!} • UTB'
                                    : 'Teknik Informatika • UTB',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Actions
                      Row(
                        children: [
                          IconButton.filledTonal(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const GuideScreen()),
                              );
                            },
                            icon: const Icon(Icons.help_outline_rounded, size: 20),
                            tooltip: 'Panduan Penggunaan',
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFFF1F5F9),
                              foregroundColor: const Color(0xFF64748B),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            onPressed: _refresh,
                            icon: const Icon(Icons.refresh_rounded, size: 20),
                            tooltip: 'Perbarui Data',
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFFEEF2FF),
                              foregroundColor: const Color(0xFF4F46E5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Date sub-header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month_outlined, size: 14, color: Color(0xFF94A3B8)),
                      const SizedBox(width: 6),
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              // Warning Banner jika Sesi E-Learning Kedaluwarsa
              if (_showAuthWarningBanner)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD97706).withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFEF3C7),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.sync_problem_rounded, color: Color(0xFFD97706), size: 18),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sesi E-Learning Kedaluwarsa',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Akun aktif di perangkat lain. Tugas tersimpan tetap aman.',
                                style: TextStyle(fontSize: 11, color: Color(0xFFB45309)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const ConnectUtbWebview()),
                            ).then((res) {
                              if (res == true && mounted) {
                                setState(() => _showAuthWarningBanner = false);
                                HomeScreen.triggerRefresh();
                              }
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD97706),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text('Perbarui'),
                        ),
                      ],
                    ),
                  ),
                ),

              // Hero Progress Banner
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FutureBuilder<List<TaskModel>>(
                    future: _tasksFuture,
                    builder: (context, snapshot) {
                      final tasks = snapshot.data ?? [];
                      return HeroBanner(tasks: tasks);
                    },
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 14)),

              // GPA Home Card
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GpaHomeCard(key: ValueKey('gpa_$_refreshKey')),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 18)),

              // Horizontal Courses Carousel
              SliverToBoxAdapter(
                child: FutureBuilder<List<CourseModel>>(
                  future: _coursesFuture,
                  builder: (context, snapshot) {
                    final courses = snapshot.data ?? [];
                    return CourseCarousel(courses: courses);
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // Search Bar & Filter Section Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search Input
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) {
                            setState(() {
                              _searchQuery = val.trim().toLowerCase();
                            });
                          },
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            hintText: 'Cari tugas, mata kuliah, atau dosen...',
                            hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                            prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF94A3B8), size: 20),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {
                                        _searchQuery = '';
                                      });
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Filter Pills
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFilterChip('ATTENTION', '🚨 Perlu Tindakan'),
                            _buildFilterChip('PENDING', '⏳ Belum Selesai'),
                            _buildFilterChip('LATE', '❌ Lewat Batas'),
                            _buildFilterChip('COMPLETED', '✅ Selesai'),
                            _buildFilterChip('ALL', '📋 Semua Tugas'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // Tasks List
              FutureBuilder<List<TaskModel>>(
                future: _tasksFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: CircularProgressIndicator(color: Color(0xFF4F46E5)),
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Column(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: Colors.red, size: 40),
                              const SizedBox(height: 10),
                              Text(
                                'Gagal memuat tugas:\n${snapshot.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  final allTasks = snapshot.data ?? [];
                  final filteredTasks = allTasks.where((t) {
                    // Category filter
                    if (_selectedFilter == 'ATTENTION') {
                      if (!t.isPending && !t.isLate) return false;
                    } else if (_selectedFilter == 'PENDING') {
                      if (!t.isPending) return false;
                    } else if (_selectedFilter == 'LATE') {
                      if (!t.isLate) return false;
                    } else if (_selectedFilter == 'COMPLETED') {
                      if (!t.isCompleted) return false;
                    }

                    // Search query
                    if (_searchQuery.isNotEmpty) {
                      final content = '${t.title} ${t.courseName} ${t.description ?? ""}'.toLowerCase();
                      if (!content.includes(_searchQuery)) return false;
                    }

                    return true;
                  }).toList();

                  if (filteredTasks.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
                        child: Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFECFDF5),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.done_all_rounded, color: Color(0xFF10B981), size: 30),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Tidak Ada Tugas Tertunda! 🎉',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Semua tugas pada kategori ini sudah bersih atau tidak ada tugas yang cocok dengan pencarian Anda.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          return TaskCard(task: filteredTasks[index]);
                        },
                        childCount: filteredTasks.length,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _selectedFilter == key;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = key;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4F46E5) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF4F46E5) : const Color(0xFFE2E8F0),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF4F46E5).withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

extension StringExtension on String {
  bool includes(String query) => toLowerCase().contains(query.toLowerCase());
}
