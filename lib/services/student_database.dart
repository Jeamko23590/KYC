import 'dart:io';
import 'dart:convert';
import '../models/student.dart';

class StudentDatabase {
  static final StudentDatabase _instance = StudentDatabase._internal();
  factory StudentDatabase() => _instance;
  StudentDatabase._internal() {
    _loadDatabase();
  }

  final Map<String, Student> _students = {};

  void _loadDatabase() {
    final dbPath = Platform.environment['STUDENT_DB_PATH'] ?? 'data/students.json';
    final file = File(dbPath);

    if (!file.existsSync()) {
      // Initialize with default test data
      _students['2643552'] = Student(
        id: '2643552',
        displayId: '26-4-3552',
        name: 'Test',
        department: 'AI',
        year: '2026',
        email: 'Test@c8nnect.com',
        faceEmbeddings: [],
      );
      _students['2648510'] = Student(
        id: '2648510',
        displayId: '26-4-8510',
        name: 'Dwight',
        department: 'AI',
        year: '2026',
        email: 'Dwight@c8nnect.com',
        faceEmbeddings: [],
      );
      _students['2649357'] = Student(
        id: '2649357',
        displayId: '26-4-9357',
        name: 'Victor',
        department: 'AI',
        year: '2026',
        email: 'Victor@c8nnect.com',
        faceEmbeddings: [],
      );
      print('✅ Initialized with ${_students.length} test students');
      return;
    }

    try {
      final content = file.readAsStringSync();
      final data = json.decode(content) as Map<String, dynamic>;
      final students = data['students'] as List<dynamic>;

      for (final studentData in students) {
        final student = Student.fromJson(studentData as Map<String, dynamic>);
        _students[student.id] = student;
      }

      print('✅ Loaded ${_students.length} students from database');
    } catch (e) {
      print('⚠️  Error loading database: $e');
    }
  }

  Future<void> saveDatabase() async {
    final dbPath = Platform.environment['STUDENT_DB_PATH'] ?? 'data/students.json';
    final file = File(dbPath);

    if (!file.existsSync()) {
      file.createSync(recursive: true);
    }

    final data = {
      'students': _students.values.map((s) => s.toJson()).toList(),
      'lastUpdated': DateTime.now().toIso8601String(),
    };

    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
    );
  }

  Student? getStudentById(String studentId) {
    final canonicalId = studentId.replaceAll(RegExp(r'\D'), '');
    return _students[canonicalId];
  }

  bool isValidStudentId(String studentId) {
    final canonicalId = studentId.replaceAll(RegExp(r'\D'), '');
    return _students.containsKey(canonicalId);
  }

  String? findValidStudentId(String text) {
    final digitsOnly = text.replaceAll(RegExp(r'\D'), '');

    // Strategy 1: Check if any valid ID exists as substring
    for (final validId in _students.keys) {
      if (digitsOnly.contains(validId)) {
        return validId;
      }
    }

    // Strategy 2: Sliding window for 7-digit IDs
    if (digitsOnly.length >= 7) {
      for (int i = 0; i <= digitsOnly.length - 7; i++) {
        final candidate = digitsOnly.substring(i, i + 7);
        if (_students.containsKey(candidate)) {
          return candidate;
        }
      }

      // Strategy 3: First 7 digits
      final firstSeven = digitsOnly.substring(0, 7);
      if (_students.containsKey(firstSeven)) {
        return firstSeven;
      }
    }

    return null;
  }

  Future<void> registerStudent(Student student) async {
    _students[student.id] = student;
    await saveDatabase();
  }

  List<Student> getAllStudents() => _students.values.toList();
}
