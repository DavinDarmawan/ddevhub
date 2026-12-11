import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';
import '../models/attendance_model.dart';
import '../models/material_model.dart';

enum SyncStatus {
  success,
  authExpired,
  networkError,
  emptyCookie,
}

class UtbSyncService {
  static const String _baseUrl = 'https://elearning.utb-univ.ac.id/api/college-student';

  static Map<String, String> _headers(String cookie) => {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        'Cookie': cookie,
        'Referer': 'https://elearning.utb-univ.ac.id/mahasiswa/beranda',
        'Accept': 'application/json, text/plain, */*',
      };

  static Future<SyncStatus> syncForStudent({
    required String nim,
    required String cookie,
  }) async {
    if (cookie.trim().isEmpty) {
      return SyncStatus.emptyCookie;
    }

    try {
      debugPrint('Mulai sinkronisasi E-Learning untuk NIM: $nim...');
      final client = Supabase.instance.client;

      // 1. Ambil seluruh mata kuliah dari UTB E-Learning
      final coursesRes = await http.get(
        Uri.parse('$_baseUrl/coursetopic-student/session'),
        headers: _headers(cookie),
      );

      if (coursesRes.statusCode == 401 || coursesRes.statusCode == 403) {
        debugPrint('Sesi kedaluwarsa (401/403) untuk NIM: $nim');
        return SyncStatus.authExpired;
      }

      if (coursesRes.statusCode != 200) {
        debugPrint('Gagal fetch courses: HTTP ${coursesRes.statusCode}');
        return SyncStatus.networkError;
      }

      final coursesData = jsonDecode(coursesRes.body);
      final rawCourses = coursesData['response']?['result'] as List? ?? [];
      debugPrint('Ditemukan ${rawCourses.length} raw sesi/topik mata kuliah untuk $nim');

      // 1. Deduplikasi mata kuliah berdasarkan class_schedule_id
      final Map<int, Map<String, dynamic>> uniqueCoursesMap = {};
      for (final c in rawCourses) {
        final cid = c['class_schedule_id'];
        if (cid == null) continue;
        if (!uniqueCoursesMap.containsKey(cid)) {
          uniqueCoursesMap[cid] = c;
        }
      }

      final List<Map<String, dynamic>> coursesPayload = [];
      final List<Map<String, dynamic>> studentCoursesPayload = [];
      final nowIso = DateTime.now().toUtc().toIso8601String();

      for (final entry in uniqueCoursesMap.entries) {
        final cid = entry.key;
        final c = entry.value;

        final courseItem = {
          'id': cid,
          'course_name': c['course_name'] ?? 'Mata Kuliah',
          'course_code': c['course_code'] ?? '',
          'lecturer_name': c['lecturer_name'] ?? '-',
          'room_name': c['room_name'] ?? '-',
          'day_name': c['day_name'] ?? '-',
          'class_time': '${c['class_start_time'] ?? ''} - ${c['class_finish_time'] ?? ''}',
          'updated_at': nowIso,
        };
        coursesPayload.add(courseItem);

        studentCoursesPayload.add({
          ...courseItem,
          'student_nim': nim,
        });
      }

      // Upsert mata kuliah ke tabel courses & student_courses
      if (coursesPayload.isNotEmpty) {
        try {
          await client.from('courses').upsert(coursesPayload);
        } catch (e) {
          debugPrint('Notice upsert courses: $e');
        }

        try {
          await client.from('student_courses').delete().eq('student_nim', nim);
          await client.from('student_courses').insert(studentCoursesPayload);
        } catch (e) {
          debugPrint('Notice insert student_courses: $e');
        }
      }

      // 2. Ambil seluruh tugas untuk setiap mata kuliah unik mahasiswa secara PARALEL
      final Map<int, Map<String, dynamic>> uniqueTasksMap = {};
      final now = DateTime.now();

      await Future.wait(
        uniqueCoursesMap.entries.map((entry) async {
          final csid = entry.key;
          final c = entry.value;
          final courseName = c['course_name'] ?? 'Mata Kuliah';

          try {
            final tasksRes = await http.get(
              Uri.parse('$_baseUrl/task/get-task-all?classScheduleId=$csid'),
              headers: _headers(cookie),
            ).timeout(const Duration(seconds: 10));

            if (tasksRes.statusCode == 200) {
              final tData = jsonDecode(tasksRes.body);
              final rawTasks = tData['response']?['result'] as List? ?? [];

              for (final t in rawTasks) {
                final taskId = t['lecturer_task_id'] ?? t['id'];
                if (taskId == null || uniqueTasksMap.containsKey(taskId)) continue;

                final finishDateStr = t['lecturer_task_finish_date'];
                final finishTimeStr = t['lecturer_task_finish_time'] ?? '23:59:00';
                DateTime? dueDt;
                if (finishDateStr != null) {
                  try {
                    dueDt = DateTime.parse('${finishDateStr}T$finishTimeStr');
                  } catch (_) {}
                }

                final subId = t['college_student_task_id'];
                String statusKey = 'SELESAI';
                String timeDiffText = '';

                if (subId == null) {
                  if (dueDt != null && now.isAfter(dueDt)) {
                    statusKey = 'TERLAMBAT';
                    final diff = now.difference(dueDt);
                    timeDiffText = diff.inDays > 0 ? 'Lewat ${diff.inDays} hari' : 'Lewat ${diff.inHours} jam';
                  } else {
                    statusKey = 'BELUM_DIKERJAKAN';
                    if (dueDt != null) {
                      final diff = dueDt.difference(now);
                      if (diff.inDays >= 2) {
                        timeDiffText = 'Sisa ${diff.inDays} hari';
                      } else if (diff.inDays == 1) {
                        timeDiffText = 'Sisa 1 hari ${diff.inHours % 24} jam';
                      } else if (diff.inHours >= 1) {
                        timeDiffText = 'Sisa ${diff.inHours} jam';
                      } else {
                        timeDiffText = 'Sisa ${diff.inMinutes} mnt';
                      }
                    }
                  }
                } else {
                  statusKey = 'SELESAI';
                  timeDiffText = 'Tepat waktu';
                }

                uniqueTasksMap[taskId] = {
                  'id': taskId,
                  'student_nim': nim,
                  'course_name': courseName,
                  'title': t['lecturer_task_title'] ?? t['title'] ?? t['task_title'] ?? 'Tugas Kuliah',
                  'description': t['lecturer_task_description'] ?? t['description'] ?? t['task_description'] ?? '',
                  'session': t['session']?.toString() ?? '-',
                  'due_date': finishDateStr,
                  'due_time': finishTimeStr,
                  'due_iso': dueDt?.toUtc().toIso8601String(),
                  'submitted_id': subId,
                  'status': statusKey,
                  'time_diff_text': timeDiffText,
                  'updated_at': nowIso,
                };
              }
            }
          } catch (e) {
            debugPrint('Error fetch tasks for $csid: $e');
          }
        }),
      );

      // Bersihkan dan masukkan tugas terbaru mahasiswa ke student_tasks
      final tasksPayload = uniqueTasksMap.values.toList();
      try {
        await client.from('student_tasks').delete().eq('student_nim', nim);
        if (tasksPayload.isNotEmpty) {
          await client.from('student_tasks').insert(tasksPayload);
          debugPrint('Berhasil sinkron ${tasksPayload.length} tugas unik untuk NIM $nim');
        }
      } catch (e) {
        debugPrint('Error insert student_tasks: $e');
      }

      // 3. Ambil dan sinkronkan data presensi kehadiran mahasiswa
      await _syncAttendance(nim: nim, cookie: cookie);

      // 4. Ambil dan sinkronkan materi perkuliahan dosen
      await _syncMaterials(nim: nim, cookie: cookie);

      return SyncStatus.success;
    } catch (e) {
      debugPrint('Error UtbSyncService.syncForStudent: $e');
      return SyncStatus.networkError;
    }
  }

  static Future<void> _syncAttendance({
    required String nim,
    required String cookie,
  }) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/attendance-student/get'),
        headers: _headers(cookie),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final rawCourses = data['response']?['result']?['courses'] as List? ?? [];
        if (rawCourses.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          final jsonStr = jsonEncode(rawCourses);
          await prefs.setString('utb_attendance_$nim', jsonStr);

          // Simpan ke Supabase app_config sebagai cloud backup
          try {
            final client = Supabase.instance.client;
            await client.from('app_config').upsert({
              'key': 'attendance_$nim',
              'value': jsonStr,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            });
          } catch (e) {
            debugPrint('Notice backup attendance to app_config: $e');
          }
          debugPrint('Berhasil sinkron ${rawCourses.length} mata kuliah presensi untuk $nim');
        }
      }
    } catch (e) {
      debugPrint('Error _syncAttendance: $e');
    }
  }

  static Future<List<CourseAttendance>> getAttendanceForStudent(String nim, [String? cookie]) async {
    if (nim.isEmpty) return [];

    // Jika ada cookie yang valid, coba refresh dari E-Learning UTB
    if (cookie != null && cookie.trim().isNotEmpty) {
      await _syncAttendance(nim: nim, cookie: cookie);
    }

    // 1. Ambil dari memori lokal HP (Super Cepat & Offline)
    try {
      final prefs = await SharedPreferences.getInstance();
      final localJson = prefs.getString('utb_attendance_$nim');
      if (localJson != null && localJson.isNotEmpty) {
        final rawList = jsonDecode(localJson) as List;
        return rawList.map((e) => CourseAttendance.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('Error parse local attendance: $e');
    }

    // 2. Fallback: Ambil dari Supabase app_config jika ada
    try {
      final client = Supabase.instance.client;
      final res = await client
          .from('app_config')
          .select('value')
          .eq('key', 'attendance_$nim')
          .maybeSingle();
      if (res != null && res['value'] != null) {
        final rawList = jsonDecode(res['value'] as String) as List;
        return rawList.map((e) => CourseAttendance.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('Error fetch attendance from Supabase: $e');
    }

    return [];
  }

  static Future<void> _syncMaterials({
    required String nim,
    required String cookie,
  }) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/navbar-courses/get'),
        headers: _headers(cookie),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final courses = data['response']?['result'] as List? ?? [];
        final List<Map<String, dynamic>> allMaterialsJson = [];

        await Future.wait(
          courses.map((c) async {
            final cName = c['course_name_id'] ?? c['course_name_en'] ?? 'Mata Kuliah';
            final cCode = c['course_code'] ?? '';
            final detail = c['detail'] as Map<String, dynamic>? ?? {};
            final lecCode = detail['lecturer_code'] ?? '';
            final lecName = detail['lecturer_name'] ?? 'Dosen Pengampu';
            final classCode = detail['class_code'] ?? '';

            if (lecCode.toString().isEmpty || cCode.toString().isEmpty) return;

            try {
              final matRes = await http.get(
                Uri.parse('$_baseUrl/material/get?username_dosen=$lecCode&course_code=$cCode&class_code=$classCode'),
                headers: _headers(cookie),
              ).timeout(const Duration(seconds: 10));
              if (matRes.statusCode == 200) {
                final matData = jsonDecode(matRes.body);
                final mats = matData['response']?['result'] as List? ?? [];
                for (final m in mats) {
                  final model = CourseMaterial.fromJson(
                    m as Map<String, dynamic>,
                    defaultCourseName: cName,
                    defaultLecturerName: lecName,
                  );
                  allMaterialsJson.add(model.toJson(includeBase64: false));
                }
              }
            } catch (e) {
              debugPrint('Error fetch materials for $cCode: $e');
            }
          }),
        );

        if (allMaterialsJson.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          final jsonStr = jsonEncode(allMaterialsJson);
          await prefs.setString('utb_materials_$nim', jsonStr);

          // Simpan ke Supabase app_config sebagai cloud backup
          try {
            final client = Supabase.instance.client;
            await client.from('app_config').upsert({
              'key': 'materials_$nim',
              'value': jsonStr,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            });
          } catch (e) {
            debugPrint('Notice backup materials to app_config: $e');
          }
          debugPrint('Berhasil sinkron ${allMaterialsJson.length} materi kuliah untuk NIM: $nim');
        }
      }
    } catch (e) {
      debugPrint('Error _syncMaterials: $e');
    }
  }

  static Future<List<CourseMaterial>> getMaterialsForStudent(String nim, [String? cookie]) async {
    if (nim.isEmpty) return [];

    final prefs = await SharedPreferences.getInstance();
    final localJson = prefs.getString('utb_materials_$nim');

    if (localJson == null && cookie != null && cookie.trim().isNotEmpty) {
      await _syncMaterials(nim: nim, cookie: cookie);
    }

    // 1. Ambil dari memori lokal HP (Super Cepat & Offline)
    try {
      final updatedJson = prefs.getString('utb_materials_$nim');
      if (updatedJson != null && updatedJson.isNotEmpty) {
        final rawList = jsonDecode(updatedJson) as List;
        return rawList.map((e) => CourseMaterial.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('Error parse local materials: $e');
    }

    // 2. Fallback: Ambil dari Supabase app_config
    try {
      final client = Supabase.instance.client;
      final res = await client
          .from('app_config')
          .select('value')
          .eq('key', 'materials_$nim')
          .maybeSingle();
      if (res != null && res['value'] != null) {
        final rawList = jsonDecode(res['value'] as String) as List;
        await prefs.setString('utb_materials_$nim', res['value'] as String);
        return rawList.map((e) => CourseMaterial.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('Error fetch materials from Supabase: $e');
    }

    return [];
  }

  static String _sanitizeFilename(String name) {
    return name.replaceAll(RegExp(r'[\/\\:*?"<>|]'), '_').trim();
  }

  static Future<File?> getLocalMaterialFile(CourseMaterial material) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final ext = material.fileExtension.isNotEmpty ? material.fileExtension : 'pdf';
      final safeTitle = _sanitizeFilename(material.title);
      final filename = '${material.studyId}_$safeTitle.$ext';
      final file = File('${dir.path}/materials/$filename');
      if (await file.exists()) {
        return file;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> openOrDownloadMaterial({
    required BuildContext context,
    required CourseMaterial material,
    String? cookie,
  }) async {
    // 1. Jika tipe link eksternal (Google Drive / Figma / YouTube)
    if (material.isLink) {
      final url = material.downloadUrl;
      if (url.isNotEmpty && (url.startsWith('http://') || url.startsWith('https://'))) {
        final uri = Uri.parse(url);
        final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tidak dapat membuka tautan materi')),
          );
        }
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tautan materi tidak valid')),
        );
      }
      return;
    }

    // 2. Jika file dokumen (PDF, PPT, DOCX)
    try {
      final existingFile = await getLocalMaterialFile(material);
      if (existingFile != null) {
        final res = await OpenFilex.open(existingFile.path);
        if (res.type != ResultType.done && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal membuka file: ${res.message}')),
          );
        }
        return;
      }

      // Perlu unduh file
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text('Mengunduh ${material.title}...', maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }

      String? base64Str = material.fileContentBase64;

      // Jika belum ada base64 di objek, ambil dari API material/get
      if (base64Str == null || base64Str.isEmpty) {
        final activeCookie = cookie ?? AuthService.currentUser?.utbCookie ?? '';
        if (activeCookie.isNotEmpty) {
          final res = await http.get(
            Uri.parse('$_baseUrl/material/get?username_dosen=${material.lecturerCode}&course_code=${material.courseCode}&class_code=${material.classCode}'),
            headers: _headers(activeCookie),
          );
          if (res.statusCode == 200) {
            final data = jsonDecode(res.body);
            final list = data['response']?['result'] as List? ?? [];
            final match = list.firstWhere(
              (m) => m['study_id'] == material.studyId || m['title'] == material.title,
              orElse: () => null,
            );
            if (match != null) {
              base64Str = match['file_content_base64'];
            }
          }
        }
      }

      if (base64Str == null || base64Str.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File materi belum tersedia dari dosen atau sesi telah kedaluwarsa')),
          );
        }
        return;
      }

      final bytes = base64Decode(base64Str);
      final dir = await getApplicationDocumentsDirectory();
      final ext = material.fileExtension.isNotEmpty ? material.fileExtension : 'pdf';
      final safeTitle = _sanitizeFilename(material.title);
      final filename = '${material.studyId}_$safeTitle.$ext';
      final file = File('${dir.path}/materials/$filename');

      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);

      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ File berhasil diunduh! Membuka dokumen...'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }

      final openRes = await OpenFilex.open(file.path);
      if (openRes.type != ResultType.done && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuka file: ${openRes.message}')),
        );
      }
    } catch (e) {
      debugPrint('Error download/open material: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $e')),
        );
      }
    }
  }
}
