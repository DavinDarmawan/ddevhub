import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/task_model.dart';
import '../models/course_model.dart';

class SupabaseService {
  static const String supabaseUrl = 'https://ycqcqxosqrkaiczwaztm.supabase.co';
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'MASUKKAN_SUPABASE_ANON_KEY_ANDA',
  );

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;

  // Fetch tasks directly via REST API (Global fallback)
  static Future<List<TaskModel>> fetchTasks() async {
    final response = await client
        .from('tasks')
        .select()
        .order('due_date', ascending: true);
    return (response as List).map((json) => TaskModel.fromJson(json)).toList();
  }

  // Fetch tasks per student NIM
  static Future<List<TaskModel>> fetchTasksForStudent(String nim) async {
    if (nim.isEmpty) return [];

    try {
      final response = await client
          .from('student_tasks')
          .select()
          .eq('student_nim', nim)
          .order('due_date', ascending: true);

      final list = (response as List).map((json) => TaskModel.fromJson(json)).toList();
      return list;
    } catch (_) {}

    return [];
  }

  // Stream tasks in real-time
  static Stream<List<TaskModel>> streamTasks() {
    return client
        .from('tasks')
        .stream(primaryKey: ['id'])
        .order('due_date', ascending: true)
        .map((data) => data.map((json) => TaskModel.fromJson(json)).toList());
  }

  // Fetch courses once (Global fallback)
  static Future<List<CourseModel>> fetchCourses() async {
    final response = await client.from('courses').select().order('course_name');
    return (response as List).map((json) => CourseModel.fromJson(json)).toList();
  }

  // Fetch courses per student NIM
  static Future<List<CourseModel>> fetchCoursesForStudent(String nim) async {
    if (nim.isEmpty) return [];

    try {
      final response = await client
          .from('student_courses')
          .select()
          .eq('student_nim', nim)
          .order('class_time');

      final list = (response as List).map((json) => CourseModel.fromJson(json)).toList();
      if (list.isNotEmpty) return list;
    } catch (_) {}

    // Fallback cerdas: jika belum ada student_courses untuk akun ini,
    // ambil jadwal dari teman yang satu kelas (misal TIF RP 24A CID)
    try {
      final myProfileRes = await client
          .from('user_profiles')
          .select('class_name')
          .eq('nim', nim)
          .maybeSingle();

      final className = myProfileRes?['class_name'] as String?;
      if (className != null && className.isNotEmpty) {
        final peerRes = await client
            .from('user_profiles')
            .select('nim')
            .eq('class_name', className)
            .neq('nim', nim)
            .limit(3);

        for (final p in (peerRes as List)) {
          final peerNim = p['nim'] as String;
          final peerCoursesRes = await client
              .from('student_courses')
              .select()
              .eq('student_nim', peerNim)
              .order('class_time');

          final peerCourses = (peerCoursesRes as List).map((json) => CourseModel.fromJson(json)).toList();
          if (peerCourses.isNotEmpty) {
            return peerCourses;
          }
        }
      }
    } catch (_) {}

    return [];
  }
}
