class TaskModel {
  final int id;
  final int? courseId;
  final String courseName;
  final String title;
  final String? description;
  final String? session;
  final String? dueDate;
  final String? dueTime;
  final String? dueIso;
  final int? submittedId;
  final String status;
  final String? timeDiffText;

  TaskModel({
    required this.id,
    this.courseId,
    required this.courseName,
    required this.title,
    this.description,
    this.session,
    this.dueDate,
    this.dueTime,
    this.dueIso,
    this.submittedId,
    required this.status,
    this.timeDiffText,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'] as int,
      courseId: json['course_id'] as int?,
      courseName: json['course_name'] as String? ?? 'Mata Kuliah',
      title: json['title'] as String? ?? 'Tanpa Judul',
      description: json['description'] as String?,
      session: json['session']?.toString(),
      dueDate: json['due_date'] as String?,
      dueTime: json['due_time'] as String?,
      dueIso: json['due_iso'] as String?,
      submittedId: json['submitted_id'] as int?,
      status: json['status'] as String? ?? 'BELUM_DIKERJAKAN',
      timeDiffText: json['time_diff_text'] as String?,
    );
  }

  // Parse deadline waktu lokal secara tepat
  DateTime? get dueDateTime {
    if (dueIso != null && dueIso!.isNotEmpty) {
      try {
        return DateTime.parse(dueIso!).toLocal();
      } catch (_) {}
    }
    if (dueDate != null && dueDate!.isNotEmpty) {
      try {
        final t = (dueTime != null && dueTime!.isNotEmpty) ? dueTime! : '23:59:00';
        return DateTime.parse('${dueDate!}T$t');
      } catch (_) {}
    }
    return null;
  }

  String get formattedSession {
    if (session == null || session!.trim().isEmpty || session == '-') return 'Sesi -';
    final s = session!.trim();
    // Jika mengandung 'pertemuan 5' atau 'sesi 5', ekstrak jadi 'Sesi 5'
    final match = RegExp(r'^(?:sesi\s*|pertemuan\s*)+(.*)$', caseSensitive: false).firstMatch(s);
    if (match != null && match.group(1)!.isNotEmpty) {
      final val = match.group(1)!.trim();
      return 'Sesi $val';
    }
    return 'Sesi $s';
  }

  // Status dinamis realtime
  bool get isCompleted =>
      status == 'SELESAI' || status == 'SELESAI_TELAT' || (submittedId != null && submittedId! > 0);

  bool get isLate {
    if (isCompleted) return false;
    final d = dueDateTime;
    if (d == null) return status == 'TERLAMBAT';
    return DateTime.now().isAfter(d);
  }

  bool get isPending {
    if (isCompleted) return false;
    final d = dueDateTime;
    if (d == null) return status == 'BELUM_DIKERJAKAN';
    return DateTime.now().isBefore(d);
  }

  // Hitung sisa waktu mundur (countdown) secara realtime
  String get dynamicTimeDiffText {
    if (isCompleted) {
      return 'Tepat waktu';
    }

    final deadline = dueDateTime;
    if (deadline == null) {
      return timeDiffText ?? 'Aktif';
    }

    final now = DateTime.now();
    final difference = deadline.difference(now);

    if (difference.isNegative) {
      // Sudah lewat deadline (Terlambat)
      final overdue = now.difference(deadline);
      if (overdue.inDays > 0) {
        final h = overdue.inHours % 24;
        return h > 0 ? 'Lewat ${overdue.inDays} hari $h jam' : 'Lewat ${overdue.inDays} hari';
      } else if (overdue.inHours > 0) {
        return 'Lewat ${overdue.inHours} jam';
      } else {
        return 'Lewat ${overdue.inMinutes} menit';
      }
    } else {
      // Masih aktif belum lewat
      final days = difference.inDays;
      final hours = difference.inHours % 24;
      final minutes = difference.inMinutes % 60;

      if (days >= 2) {
        return hours > 0 ? 'Sisa $days hari $hours jam' : 'Sisa $days hari';
      } else if (days == 1) {
        return 'Sisa 1 hari $hours jam';
      } else if (difference.inHours >= 1) {
        return 'Sisa $hours jam $minutes mnt';
      } else if (difference.inMinutes > 0) {
        return 'Sisa $minutes menit!';
      } else {
        return 'Kurang 1 menit!';
      }
    }
  }
}
