class SemesterGpaRecord {
  final String id;
  final int semesterNumber;
  final double ips;
  final int sks;
  final String? note;

  SemesterGpaRecord({
    required this.id,
    required this.semesterNumber,
    required this.ips,
    required this.sks,
    this.note,
  });

  double get totalPoints => ips * sks;

  Map<String, dynamic> toJson() => {
        'id': id,
        'semester_number': semesterNumber,
        'ips': ips,
        'sks': sks,
        'note': note,
      };

  factory SemesterGpaRecord.fromJson(Map<String, dynamic> json) =>
      SemesterGpaRecord(
        id: json['id'] as String? ?? '',
        semesterNumber: json['semester_number'] as int? ?? 1,
        ips: (json['ips'] as num?)?.toDouble() ?? 0.0,
        sks: json['sks'] as int? ?? 0,
        note: json['note'] as String?,
      );
}

class CourseSimulationItem {
  final String id;
  String courseName;
  int sks;
  String grade;

  CourseSimulationItem({
    required this.id,
    required this.courseName,
    this.sks = 3,
    this.grade = 'A',
  });

  static const Map<String, double> gradeScale = {
    'A': 4.0,
    'AB': 3.5,
    'B': 3.0,
    'BC': 2.5,
    'C': 2.0,
    'D': 1.0,
    'E': 0.0,
  };

  static const Map<String, String> gradeDescriptions = {
    'A': 'Amat baik',
    'AB': 'Antara baik & sangat baik',
    'B': 'Baik',
    'BC': 'Antara cukup & baik',
    'C': 'Cukup',
    'D': 'Hampir cukup',
    'E': 'Kurang/gagal',
  };

  double get gradePoint => gradeScale[grade] ?? 0.0;
  double get totalPoints => gradePoint * sks;
}
