import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/gpa_model.dart';

class GpaService {
  static const String _prefix = 'gpa_records_';

  static String _getKey(String nim) {
    final clean = nim.trim().isEmpty ? 'guest' : nim.trim();
    return '$_prefix$clean';
  }

  static Future<List<SemesterGpaRecord>> getRecords(String nim) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_getKey(nim));
    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decoded = jsonDecode(jsonString);
      final records = decoded.map((item) => SemesterGpaRecord.fromJson(item as Map<String, dynamic>)).toList();
      records.sort((a, b) => a.semesterNumber.compareTo(b.semesterNumber));
      return records;
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveRecord(String nim, SemesterGpaRecord record) async {
    final records = await getRecords(nim);
    final index = records.indexWhere((r) => r.id == record.id || r.semesterNumber == record.semesterNumber);
    if (index >= 0) {
      records[index] = record;
    } else {
      records.add(record);
    }
    await _persist(nim, records);
  }

  static Future<void> deleteRecord(String nim, String id) async {
    final records = await getRecords(nim);
    records.removeWhere((r) => r.id == id);
    await _persist(nim, records);
  }

  static Future<void> clearAll(String nim) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_getKey(nim));
  }

  static Future<void> _persist(String nim, List<SemesterGpaRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    records.sort((a, b) => a.semesterNumber.compareTo(b.semesterNumber));
    final jsonList = records.map((r) => r.toJson()).toList();
    await prefs.setString(_getKey(nim), jsonEncode(jsonList));
  }

  static double calculateCgpa(List<SemesterGpaRecord> records) {
    if (records.isEmpty) return 0.0;
    int totalSks = 0;
    double totalPoints = 0.0;
    for (final r in records) {
      if (r.sks > 0) {
        totalSks += r.sks;
        totalPoints += (r.ips * r.sks);
      }
    }
    if (totalSks == 0) return 0.0;
    final cgpa = totalPoints / totalSks;
    return double.parse(cgpa.toStringAsFixed(2));
  }

  static int calculateTotalSks(List<SemesterGpaRecord> records) {
    int total = 0;
    for (final r in records) {
      total += r.sks;
    }
    return total;
  }

  static String getPredicate(double ipk) {
    if (ipk >= 3.51) return 'Dengan Pujian (Cum Laude)';
    if (ipk >= 3.00) return 'Sangat Memuaskan';
    if (ipk >= 2.75) return 'Memuaskan';
    if (ipk >= 2.00) return 'Cukup';
    if (ipk > 0) return 'Perlu Peningkatan';
    return 'Belum Ada Data';
  }
}
