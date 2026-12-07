class UserModel {
  final String nim;
  final String name;
  final String? password;
  final String role; // 'admin' atau 'student'
  final String? className;
  final String? utbCookie;
  final bool isConnected;

  UserModel({
    required this.nim,
    required this.name,
    this.password,
    this.role = 'student',
    this.className,
    this.utbCookie,
    this.isConnected = false,
  });

  bool get isAdmin => role == 'admin';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      nim: json['nim'] as String? ?? '',
      name: json['name'] as String? ?? 'Mahasiswa',
      password: json['password'] as String?,
      role: json['role'] as String? ?? 'student',
      className: json['class_name'] as String? ?? 'TIF RP 24A CID',
      utbCookie: json['utb_cookie'] as String?,
      isConnected: json['is_connected'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nim': nim,
      'name': name,
      if (password != null) 'password': password,
      'role': role,
      'class_name': className,
      'utb_cookie': utbCookie,
      'is_connected': isConnected,
    };
  }
}
