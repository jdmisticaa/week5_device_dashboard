
import 'package:flutter/material.dart';
import '../models/student_model.dart';
import '../services/student_storage_service.dart';
import 'registration_screen.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final storageService = StudentStorageService();
  final searchController = TextEditingController();

  late Future<List<StudentModel>> studentsFuture;

  String searchQuery = '';
  String selectedProgram = 'All Programs';
  bool isBusy = false;

  static const Color primaryColor = Color(0xFFB71C1C);

  final programs = [
    'All Programs',
    'BS Information Technology',
    'BS Computer Science',
    'BS Information Systems',
    'BS Computer Engineering',
  ];

  @override
  void initState() {
    super.initState();
    refreshStudents();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void refreshStudents() {
    studentsFuture = storageService.getStudents();
  }

  Future<void> addStudent() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const RegistrationScreen(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      setState(() {
        refreshStudents();
      });
    }
  }

  Future<void> editStudent(
    int index,
    StudentModel student,
  ) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RegistrationScreen(
          student: student,
          studentIndex: index,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      setState(() {
        refreshStudents();
      });
    }
  }

  Future<void> deleteStudent(
    int index,
    StudentModel student,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Student?'),
        content: Text(
          'Are you sure you want to delete '
          '${student.fullName}?\n\n'
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => isBusy = true);

    try {
      await storageService.deleteStudent(index);

      if (!mounted) return;

      setState(() {
        refreshStudents();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Student deleted successfully!'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => isBusy = false);
      }
    }
  }

  Widget infoTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  Widget studentCard(
    int studentIndex,
    StudentModel student,
  ) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 25,
                  backgroundColor: Color(0xFFFCE4EC),
                  child: Icon(
                    Icons.person,
                    color: primaryColor,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.fullName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        student.studentNumber,
                        style: const TextStyle(
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const Divider(height: 24),

            infoTile('Email', student.email),
            infoTile('Program', student.program),
            infoTile('Year Level', student.yearLevel),
            infoTile(
              'Grade',
              student.grade?.toStringAsFixed(2) ??
                  'Not yet graded',
            ),
            infoTile(
              'Contact',
              student.contactNumber.isEmpty
                  ? 'Not provided'
                  : student.contactNumber,
            ),
            infoTile(
              'Address',
              student.address.isEmpty
                  ? 'Not provided'
                  : student.address,
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isBusy
                        ? null
                        : () => editStudent(
                              studentIndex,
                              student,
                            ),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                    style: FilledButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy
                        ? null
                        : () => deleteStudent(
                              studentIndex,
                              student,
                            ),
                    icon: const Icon(
                      Icons.delete_outline,
                    ),
                    label: const Text('Delete'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Management'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Records',
            onPressed: isBusy
                ? null
                : () {
                    setState(() {
                      refreshStudents();
                    });
                  },
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: isBusy ? null : addStudent,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Add Student'),
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              16, 16, 16, 8,
            ),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: 'Search Student',
                hintText: 'Enter student ID or name',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();

                          setState(() {
                            searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value.trim().toLowerCase();
                });
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              16, 8, 16, 8,
            ),
            child: DropdownButtonFormField<String>(
              initialValue: selectedProgram,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Filter by Program',
                prefixIcon: Icon(Icons.filter_list),
                border: OutlineInputBorder(),
              ),
              items: programs.map((program) {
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
                  setState(() {
                    selectedProgram = value;
                  });
                }
              },
            ),
          ),

          Expanded(
            child: FutureBuilder<List<StudentModel>>(
              future: studentsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Unable to load student records.',
                    ),
                  );
                }

                final students = snapshot.data ?? [];

                final filteredIndices = List<int>.generate(
                  students.length,
                  (index) => index,
                ).where((index) {
                  final student = students[index];

                  final matchesSearch =
                      student.fullName
                          .toLowerCase()
                          .contains(searchQuery) ||
                      student.studentNumber
                          .toLowerCase()
                          .contains(searchQuery);

                  final matchesProgram =
                      selectedProgram == 'All Programs' ||
                      student.program == selectedProgram;

                  return matchesSearch && matchesProgram;
                }).toList();

                return Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Showing ${filteredIndices.length} '
                        'of ${students.length} students',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    Expanded(
                      child: filteredIndices.isEmpty
                          ? Center(
                              child: Text(
                                students.isEmpty
                                    ? 'No registered students yet.'
                                    : 'No matching students found.',
                              ),
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(
                                16, 0, 16, 100,
                              ),
                              itemCount:
                                  filteredIndices.length,
                              itemBuilder: (context, index) {
                                final originalIndex =
                                    filteredIndices[index];

                                final student =
                                    students[originalIndex];

                                return studentCard(
                                  originalIndex,
                                  student,
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
