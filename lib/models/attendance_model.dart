class AttendanceSession {
  final String sessionName; // "1", "2", ... "UTS", "9", ... "UAS"
  final String? statusCode; // "1", "0", "2", "3", or null

  AttendanceSession({
    required this.sessionName,
    this.statusCode,
  });

  bool get isPresent => statusCode == '1';
  bool get isAbsent => statusCode == '0';
  bool get isSick => statusCode == '2';
  bool get isPermitted => statusCode == '3';
  bool get isPending =>
      statusCode == null || statusCode == '-' || statusCode == '' || statusCode == 'null';

  String get label {
    if (isPresent) return 'Hadir';
    if (isAbsent) return 'Tidak Hadir';
    if (isSick) return 'Sakit';
    if (isPermitted) return 'Izin';
    return 'Belum Mulai';
  }

  factory AttendanceSession.fromJson(Map<String, dynamic> json) {
    return AttendanceSession(
      sessionName: json['pertemuan']?.toString() ?? '-',
      statusCode: json['status_presensi']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pertemuan': sessionName,
      'status_presensi': statusCode,
    };
  }
}

class CourseAttendance {
  final String courseName;
  final List<AttendanceSession> sessions;

  CourseAttendance({
    required this.courseName,
    required this.sessions,
  });

  factory CourseAttendance.fromJson(Map<String, dynamic> json) {
    final list = json['presensi'] as List? ?? [];
    return CourseAttendance(
      courseName: json['course_name']?.toString() ?? 'Mata Kuliah',
      sessions: list
          .map((e) => AttendanceSession.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'course_name': courseName,
      'presensi': sessions.map((e) => e.toJson()).toList(),
    };
  }

  int get totalPresent => sessions.where((s) => s.isPresent).length;
  int get totalAbsent => sessions.where((s) => s.isAbsent).length;
  int get totalSick => sessions.where((s) => s.isSick).length;
  int get totalPermitted => sessions.where((s) => s.isPermitted).length;

  // Pertemuan yang sudah terlaksana (hadir, alpa, sakit, izin)
  int get totalConducted =>
      totalPresent + totalAbsent + totalSick + totalPermitted;

  // Persentase kehadiran
  double get attendancePercentage {
    if (totalConducted == 0) return 100.0;
    return (totalPresent / totalConducted) * 100.0;
  }

  // Batas aman untuk syarat UAS (minimal 75% kehadiran)
  bool get isSafeForUAS => attendancePercentage >= 75.0;
}
