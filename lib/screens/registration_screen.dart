
import 'package:flutter/material.dart';
import '../models/student_model.dart';
import '../services/student_storage_service.dart';

class RegistrationScreen extends StatefulWidget {
  final StudentModel? student;
  final int? studentIndex;

  const RegistrationScreen({
    super.key,
    this.student,
    this.studentIndex,
  }) : assert(
          (student == null) == (studentIndex == null),
        );

  @override
  State<RegistrationScreen> createState() =>
      _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final formKey = GlobalKey<FormState>();

  final studentNumberController = TextEditingController();
  final fullNameController = TextEditingController();
  final emailController = TextEditingController();
  final contactNumberController = TextEditingController();
  final addressController = TextEditingController();
  final gradeController = TextEditingController();

  String selectedProgram = 'BS Information Technology';
  String selectedYear = '1st Year';
  bool isSaving = false;

  bool get isEditing => widget.student != null;

  @override
  void initState() {
    super.initState();

    final student = widget.student;

    if (student != null) {
      studentNumberController.text = student.studentNumber;
      fullNameController.text = student.fullName;
      emailController.text = student.email;
      contactNumberController.text = student.contactNumber;
      addressController.text = student.address;
      gradeController.text = student.grade?.toString() ?? '';

      selectedProgram = student.program;
      selectedYear = student.yearLevel;
    }
  }

  @override
  void dispose() {
    studentNumberController.dispose();
    fullNameController.dispose();
    emailController.dispose();
    contactNumberController.dispose();
    addressController.dispose();
    gradeController.dispose();
    super.dispose();
  }

  Future<void> saveStudent() async {
    if (isSaving) return;
    if (!formKey.currentState!.validate()) return;

    setState(() => isSaving = true);

    final student = StudentModel(
      studentNumber: studentNumberController.text.trim(),
      fullName: fullNameController.text.trim(),
      email: emailController.text.trim(),
      program: selectedProgram,
      yearLevel: selectedYear,
      contactNumber: contactNumberController.text.trim(),
      address: addressController.text.trim(),
      grade: double.parse(gradeController.text.trim()),
    );

    try {
      final storageService = StudentStorageService();

      if (isEditing) {
        await storageService.updateStudent(
          widget.studentIndex!,
          student,
        );
      } else {
        await storageService.saveStudent(student);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Student information updated successfully!'
                : 'Student information saved successfully!',
          ),
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'Edit Student' : 'Student Registration',
        ),
        backgroundColor: const Color(0xFFB71C1C),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              isEditing
                  ? 'Update Student Information'
                  : 'Enter Student Information',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            TextFormField(
              controller: studentNumberController,
              keyboardType: TextInputType.text,
              decoration: const InputDecoration(
                labelText: 'Student Number',
                hintText: 'Example: 2024-2-02828',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter student number';
                }

                if (!RegExp(r'^\d+(?:-\d+)*$')
                    .hasMatch(value.trim())) {
                  return 'Use numbers and dashes only';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: fullNameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty
                      ? 'Please enter full name'
                      : null,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter email';
                }

                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                    .hasMatch(value.trim())) {
                  return 'Please enter a valid email';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              initialValue: selectedProgram,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Program',
                border: OutlineInputBorder(),
              ),
              items: [
                'BS Information Technology',
                'BS Computer Science',
                'BS Information Systems',
                'BS Computer Engineering',
              ].map((program) {
                return DropdownMenuItem(
                  value: program,
                  child: Text(
                    program,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedProgram = value);
                }
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              initialValue: selectedYear,
              decoration: const InputDecoration(
                labelText: 'Year Level',
                border: OutlineInputBorder(),
              ),
              items: [
                '1st Year',
                '2nd Year',
                '3rd Year',
                '4th Year',
              ].map((year) {
                return DropdownMenuItem(
                  value: year,
                  child: Text(year),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedYear = value);
                }
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: gradeController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Grade',
                hintText: 'e.g. 95.5',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter grade';
                }

                final grade = double.tryParse(value.trim());

                if (grade == null || !grade.isFinite) {
                  return 'Please enter a valid grade';
                }

                if (grade < 0 || grade > 100) {
                  return 'Grade must be between 0 and 100';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: contactNumberController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Contact Number (Optional)',
                hintText: 'e.g. 09123456789',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final contact = value?.trim() ?? '';

                if (contact.isNotEmpty &&
                    !RegExp(r'^09\d{9}$').hasMatch(contact)) {
                  return 'Enter a valid 11-digit mobile number';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: addressController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Address (Optional)',
                hintText: 'Enter your address',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 24),

            FilledButton.icon(
              onPressed: isSaving ? null : saveStudent,
              icon: Icon(
                isEditing ? Icons.edit : Icons.save,
              ),
              label: Text(
                isSaving
                    ? 'Saving...'
                    : isEditing
                        ? 'Update Student Information'
                        : 'Save Student Information',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
