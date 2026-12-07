class CourseModel {
  final int id;
  final String courseName;
  final String? courseCode;
  final String? lecturerName;
  final String? roomName;
  final String? dayName;
  final String? classTime;

  CourseModel({
    required this.id,
    required this.courseName,
    this.courseCode,
    this.lecturerName,
    this.roomName,
    this.dayName,
    this.classTime,
  });

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    return CourseModel(
      id: json['id'] as int,
      courseName: json['course_name'] as String? ?? 'Mata Kuliah',
      courseCode: json['course_code'] as String?,
      lecturerName: json['lecturer_name'] as String?,
      roomName: json['room_name'] as String?,
      dayName: json['day_name'] as String?,
      classTime: json['class_time'] as String?,
    );
  }
}
