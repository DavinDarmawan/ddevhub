import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:utb_tracker_mobile/models/gpa_model.dart';
import 'package:utb_tracker_mobile/screens/login_screen.dart';
import 'package:utb_tracker_mobile/services/gpa_service.dart';

void main() {
  group('DDev Hub Login & Register UI Tests', () {
    testWidgets('LoginScreen renders Masuk and Daftar Baru modes cleanly', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      expect(find.text('DDev Hub'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Daftar Baru'), findsOneWidget);
      expect(find.text('Masuk ke Aplikasi'), findsOneWidget);

      // Switch to Daftar Baru mode
      await tester.tap(find.text('Daftar Baru'));
      await tester.pumpAndSettle();

      expect(find.text('Nama Lengkap'), findsOneWidget);
      expect(find.text('Kelas Perkuliahan'), findsOneWidget);
      expect(find.textContaining('WAJIB BERBEDA'), findsOneWidget);
      expect(find.text('Daftar & Masuk ke Aplikasi'), findsOneWidget);
    });
  });

  group('DDev Hub UTB GPA Calculation Tests', () {
    test('UTB official grade scale maps correctly', () {
      expect(CourseSimulationItem.gradeScale['A'], 4.0);
      expect(CourseSimulationItem.gradeScale['AB'], 3.5);
      expect(CourseSimulationItem.gradeScale['B'], 3.0);
      expect(CourseSimulationItem.gradeScale['BC'], 2.5);
      expect(CourseSimulationItem.gradeScale['C'], 2.0);
      expect(CourseSimulationItem.gradeScale['D'], 1.0);
      expect(CourseSimulationItem.gradeScale['E'], 0.0);
    });

    test('CGPA and predicate calculation returns accurate result', () {
      final records = [
        SemesterGpaRecord(id: '1', semesterNumber: 1, ips: 3.50, sks: 20),
        SemesterGpaRecord(id: '2', semesterNumber: 2, ips: 3.80, sks: 20),
      ];

      final cgpa = GpaService.calculateCgpa(records);
      expect(cgpa, 3.65);
      expect(GpaService.calculateTotalSks(records), 40);
      expect(GpaService.getPredicate(cgpa), 'Dengan Pujian (Cum Laude)');
    });
  });
}
