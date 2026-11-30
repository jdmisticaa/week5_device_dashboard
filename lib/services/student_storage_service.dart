
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/student_model.dart';

class StudentStorageService {
  static const String storageKey = 'students';

  Future<void> saveStudent(StudentModel student) async {
    final prefs = await SharedPreferences.getInstance();

    final students = await getStudents();
    students.add(student);

    final encodedStudents = students
        .map((student) => jsonEncode(student.toJson()))
        .toList();

    await prefs.setStringList(storageKey, encodedStudents);
  }

  Future<List<StudentModel>> getStudents() async {
    final prefs = await SharedPreferences.getInstance();

    final storedStudents =
        prefs.getStringList(storageKey) ?? [];

    return storedStudents.map((studentJson) {
      return StudentModel.fromJson(
        jsonDecode(studentJson) as Map<String, dynamic>,
      );
    }).toList();
  }


  Future<void> deleteStudent(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final students = await getStudents();

    if (index < 0 || index >= students.length) {
      throw RangeError('Student not found');
    }

    students.removeAt(index);

    final encodedStudents = students
        .map((student) => jsonEncode(student.toJson()))
        .toList();

    final saved = await prefs.setStringList(
      storageKey,
      encodedStudents,
    );

    if (!saved) {
      throw Exception('Unable to update student records');
    }
  }

Future<void> updateStudent(
  int index,
  StudentModel updatedStudent,
) async {
  final prefs = await SharedPreferences.getInstance();
  final students = await getStudents();

  if (index < 0 || index >= students.length) {
    throw RangeError('Student not found');
  }

  students[index] = updatedStudent;

  final encodedStudents = students
      .map((student) => jsonEncode(student.toJson()))
      .toList();

  final saved = await prefs.setStringList(
    storageKey,
    encodedStudents,
  );

  if (!saved) {
    throw Exception('Unable to update student record');
  }
}

}
