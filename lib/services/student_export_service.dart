
import 'dart:io';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:path_provider/path_provider.dart';
import '../models/student_model.dart';

class StudentExportService {
  Future<String?> exportStudent(StudentModel student) async {
    final directory = await getTemporaryDirectory();

    final safeNumber = student.studentNumber.replaceAll(
      RegExp(r'[^a-zA-Z0-9_-]'),
      '_',
    );

    final fileName = 'student_$safeNumber.txt';
    final file = File('${directory.path}/$fileName');

    final content = '''
LPU STUDENT INFORMATION

Student Number: ${student.studentNumber}
Full Name: ${student.fullName}
Email: ${student.email}
Program: ${student.program}
Year Level: ${student.yearLevel}
Contact Number: ${student.contactNumber.isEmpty ? 'Not provided' : student.contactNumber}
Address: ${student.address.isEmpty ? 'Not provided' : student.address}
Grade: ${student.grade?.toStringAsFixed(2) ?? 'Not yet graded'}
''';

    await file.writeAsString(content);

    final savedLocation = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
        sourceFilePath: file.path,
        fileName: fileName,
        mimeTypesFilter: ['text/plain'],
      ),
    );

    return savedLocation;
  }
}
