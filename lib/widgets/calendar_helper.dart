import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/task_model.dart';
import '../models/course_model.dart';

class CalendarHelper {
  static Future<void> addToGoogleCalendar(TaskModel task) async {
    final cleanDate = (task.dueDate ?? '').replaceAll('-', '');
    final cleanTime = (task.dueTime ?? '23:59:00').replaceAll(':', '');
    final dateParam = '${cleanDate}T$cleanTime/${cleanDate}T$cleanTime';

    final uri = Uri(
      scheme: 'https',
      host: 'calendar.google.com',
      path: 'calendar/render',
      queryParameters: {
        'action': 'TEMPLATE',
        'text': '[TUGAS UTB] [${task.courseName}] ${task.title}',
        'dates': dateParam,
        'ctz': 'Asia/Jakarta',
        'details': 'Mata Kuliah: ${task.courseName}\n'
            'Pertemuan: Sesi ${task.session ?? "-"}\n'
            'Batas Akhir: ${task.dueDate ?? ""} ${task.dueTime ?? ""}\n\n'
            'Instruksi:\n${task.description ?? "Tidak ada instruksi tertulis."}\n\n'
            'Portal E-Learning: https://elearning.utb-univ.ac.id/',
        'location': 'E-Learning UTB (https://elearning.utb-univ.ac.id/)',
      },
    );

    debugPrint('Membuka Calendar: $uri');
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      debugPrint('Fallback launch calendar: $e');
      try {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (err) {
        debugPrint('Gagal membuka kalender: $err');
      }
    }
  }

  static Future<void> openElearning() async {
    final uri = Uri.parse('https://elearning.utb-univ.ac.id/mahasiswa/beranda');
    debugPrint('Membuka Portal UTB: $uri');
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      debugPrint('Fallback launch UTB: $e');
      try {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (err) {
        debugPrint('Gagal membuka browser UTB: $err');
      }
    }
  }

  static Future<void> addCourseToGoogleCalendar(CourseModel course) async {
    final uri = Uri(
      scheme: 'https',
      host: 'calendar.google.com',
      path: 'calendar/render',
      queryParameters: {
        'action': 'TEMPLATE',
        'text': '[KULIAH UTB] ${course.courseName}',
        'ctz': 'Asia/Jakarta',
        'details': 'Mata Kuliah: ${course.courseName}\n'
            'Kode: ${course.courseCode ?? "-"}\n'
            'Hari: ${course.dayName ?? "-"}\n'
            'Waktu: ${course.classTime ?? "-"}\n'
            'Ruangan: ${course.roomName ?? "-"}\n'
            'Dosen: ${course.lecturerName ?? "-"}\n\n'
            'Universitas Teknologi Bandung (UTB)',
        'location': course.roomName == 'Online' ? 'Kuliah Online UTB' : 'Ruang ${course.roomName ?? "Kampus UTB Bandung"}',
      },
    );

    debugPrint('Membuka Calendar Kuliah: $uri');
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      debugPrint('Fallback launch calendar: $e');
      try {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (err) {
        debugPrint('Gagal membuka kalender: $err');
      }
    }
  }
}
