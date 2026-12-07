class CourseMaterial {
  final int studyId;
  final String courseCode;
  final String courseName;
  final String classCode;
  final String session;
  final String title;
  final String description;
  final String lecturerCode;
  final String lecturerName;
  final String fileName;
  final String filePath;
  final String fileExtension;
  final String? linkContent;
  final String? fileCreatedDate;
  final bool hasBase64;
  final String? fileContentBase64;

  CourseMaterial({
    required this.studyId,
    required this.courseCode,
    required this.courseName,
    required this.classCode,
    required this.session,
    required this.title,
    required this.description,
    required this.lecturerCode,
    required this.lecturerName,
    required this.fileName,
    required this.filePath,
    required this.fileExtension,
    this.linkContent,
    this.fileCreatedDate,
    this.hasBase64 = false,
    this.fileContentBase64,
  });

  bool get isLink =>
      fileExtension.toLowerCase() == 'link' ||
      (linkContent != null &&
          (linkContent!.startsWith('http://') ||
              linkContent!.startsWith('https://'))) ||
      fileName.startsWith('http://') ||
      fileName.startsWith('https://');

  String get downloadUrl {
    if (linkContent != null && linkContent!.startsWith('http')) {
      return linkContent!;
    }
    if (fileName.startsWith('http')) {
      return fileName;
    }
    return '';
  }

  factory CourseMaterial.fromJson(Map<String, dynamic> json, {String? defaultCourseName, String? defaultLecturerName}) {
    final rawExt = (json['file_extension'] ?? '').toString().toLowerCase().replaceAll('.', '');
    final b64 = json['file_content_base64'] as String?;
    final link = json['link_content'] ?? json['file_link'] ?? (json['file_path'] == 'link' ? json['file_name'] : null);

    return CourseMaterial(
      studyId: json['study_id'] is int ? json['study_id'] : int.tryParse(json['study_id']?.toString() ?? '0') ?? 0,
      courseCode: json['course_code']?.toString() ?? '',
      courseName: json['course_name']?.toString() ?? defaultCourseName ?? 'Mata Kuliah',
      classCode: json['class_code']?.toString() ?? '',
      session: json['session']?.toString() ?? '1',
      title: (json['title'] ?? json['study_title'] ?? json['file_name'] ?? 'Materi Perkuliahan').toString(),
      description: json['description']?.toString() ?? '',
      lecturerCode: json['username'] ?? json['lecturer_code'] ?? '',
      lecturerName: json['lecturer_name']?.toString() ?? defaultLecturerName ?? 'Dosen Pengampu',
      fileName: json['file_name']?.toString() ?? '',
      filePath: json['file_path']?.toString() ?? '',
      fileExtension: rawExt.isEmpty ? (link != null ? 'link' : 'file') : rawExt,
      linkContent: link?.toString(),
      fileCreatedDate: json['file_created_date']?.toString(),
      hasBase64: (b64 != null && b64.isNotEmpty) || (json['has_base64'] == true),
      fileContentBase64: b64,
    );
  }

  Map<String, dynamic> toJson({bool includeBase64 = false}) {
    return {
      'study_id': studyId,
      'course_code': courseCode,
      'course_name': courseName,
      'class_code': classCode,
      'session': session,
      'title': title,
      'description': description,
      'lecturer_code': lecturerCode,
      'lecturer_name': lecturerName,
      'file_name': fileName,
      'file_path': filePath,
      'file_extension': fileExtension,
      'link_content': linkContent,
      'file_created_date': fileCreatedDate,
      'has_base64': hasBase64 || (fileContentBase64 != null && fileContentBase64!.isNotEmpty),
      if (includeBase64 && fileContentBase64 != null) 'file_content_base64': fileContentBase64,
    };
  }
}
