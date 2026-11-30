
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/student_model.dart';
import '../services/student_storage_service.dart';
import '../services/api_service.dart';
import 'registration_screen.dart';
import 'summary_screen.dart';
import 'online_directory_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() =>
      _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final StudentStorageService storageService =
      StudentStorageService();

  final apiService = ApiService();

  Timer? syncTimer;
  int? onlineUserCount;
  DateTime? lastSynced;

  bool isSyncing = false;
  String syncStatus = 'Connecting...';

  List<StudentModel> students = [];
  bool isLoading = true;
  String? errorMessage;

  static const Color primaryColor = Color(0xFFB71C1C);

  @override
  void initState() {
    super.initState();

    loadStudents();
    syncUsers();

    syncTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) {
        if (mounted &&
            ModalRoute.of(context)?.isCurrent == true) {
          syncUsers();
        }
      },
    );
  }

  @override
  void dispose() {
    syncTimer?.cancel();
    super.dispose();
  }

  Future<void> syncUsers() async {
    if (!mounted || isSyncing) return;

    setState(() {
      isSyncing = true;
      syncStatus = 'Syncing...';
    });

    try {
      final users = await apiService.fetchUsers();

      if (!mounted) return;

      setState(() {
        onlineUserCount = users.length;
        lastSynced = DateTime.now();
        syncStatus = 'Online';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        syncStatus = 'Connection failed';
      });
    } finally {
      if (mounted) {
        setState(() => isSyncing = false);
      }
    }
  }

  Future<void> refreshDashboard() async {
    await Future.wait([
      loadStudents(),
      syncUsers(),
    ]);
  }

  String get formattedSyncTime {
    final time = lastSynced;

    if (time == null) {
      return 'Not yet synchronized';
    }

    String two(int value) =>
        value.toString().padLeft(2, '0');

    return '${time.year}-${two(time.month)}-${two(time.day)} '
        '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  }

  Widget syncStatusCard() {
    final color = isSyncing
        ? Colors.orange
        : syncStatus == 'Online'
            ? Colors.green
            : Colors.red;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Synchronization Status',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Icon(
                  Icons.circle,
                  color: color,
                  size: 14,
                ),
                const SizedBox(width: 8),
                Text(
                  syncStatus,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const Divider(height: 24),

            const Text(
              'Last Synced',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 4),

            Text(formattedSyncTime),

            const SizedBox(height: 8),

            Text(
              'Users Retrieved: ${onlineUserCount?.toString() ?? 'N/A'}',
            ),

            const SizedBox(height: 8),

            const Text(
              'Automatic sync every 15 seconds',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isSyncing ? null : syncUsers,
                icon: const Icon(Icons.sync),
                label: Text(
                  isSyncing ? 'Syncing...' : 'Sync Now',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> loadStudents() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final records = await storageService.getStudents();

      if (!mounted) return;

      setState(() {
        students = records;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to load student records.';
        isLoading = false;
      });
    }
  }

  int get totalStudents => students.length;

  List<StudentModel> get gradedStudents =>
      students.where((student) => student.grade != null).toList();

  double? get averageGrade {
    final records = gradedStudents;

    if (records.isEmpty) return null;

    final total = records.fold<double>(
      0,
      (sum, student) => sum + student.grade!,
    );

    return total / records.length;
  }

  StudentModel? get topPerformer {
    final records = gradedStudents;

    if (records.isEmpty) return null;

    return records.reduce(
      (a, b) => a.grade! >= b.grade! ? a : b,
    );
  }

  Future<void> openRegistration() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegistrationScreen(),
      ),
    );

    if (!mounted) return;

    await loadStudents();
  }

  Future<void> openStudentRecords() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SummaryScreen(),
      ),
    );

    if (!mounted) return;

    await loadStudents();
  }

  Future<void> openOnlineDirectory() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const OnlineDirectoryScreen(),
      ),
    );

    if (!mounted) return;

    await syncUsers();
  }

  Widget statisticCard({
    required IconData icon,
    required String title,
    required String value,
    String? subtitle,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 30,
              color: primaryColor,
            ),

            const SizedBox(height: 8),

            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),

            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 1,
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFFCE4EC),
          child: Icon(
            icon,
            color: primaryColor,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topStudent = topPerformer;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Management'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Dashboard',
            onPressed: isLoading ? null : refreshDashboard,
          ),
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(errorMessage!),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: loadStudents,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: refreshDashboard,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 800,
                      ),
                      child: ListView(
                        physics:
                            const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          const Text(
                            'Dashboard Overview',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 4),

                          const Text(
                            'LPU Student Information Management System',
                            style: TextStyle(
                              color: Colors.black54,
                            ),
                          ),

                          const SizedBox(height: 20),

                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics:
                                const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            mainAxisExtent: 200,
                            children: [
                              statisticCard(
                                icon: Icons.people,
                                title: 'Total Students',
                                value: totalStudents.toString(),
                              ),

                              statisticCard(
                                icon: Icons.school,
                                title: 'Average Grade',
                                value: averageGrade
                                        ?.toStringAsFixed(2) ??
                                    'N/A',
                              ),

                              statisticCard(
                                icon: Icons.emoji_events,
                                title: 'Top Performer',
                                value: topStudent?.fullName ??
                                    'N/A',
                                subtitle:
                                    'Highest Grade: ${topStudent?.grade?.toStringAsFixed(2) ?? 'N/A'}',
                              ),

                              statisticCard(
                                icon: Icons.public,
                                title: 'Online Users',
                                value:
                                    onlineUserCount?.toString() ??
                                        'N/A',
                                subtitle: syncStatus == 'Online'
                                    ? 'Retrieved from API'
                                    : syncStatus,
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          syncStatusCard(),

                          const SizedBox(height: 24),

                          const Text(
                            'Quick Actions',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 12),

                          actionCard(
                            icon: Icons.person_add,
                            title: 'Add Student',
                            subtitle: 'Register a new student',
                            onTap: openRegistration,
                          ),

                          actionCard(
                            icon: Icons.people_alt,
                            title: 'Student Records',
                            subtitle:
                                'View and manage student records',
                            onTap: openStudentRecords,
                          ),

                          actionCard(
                            icon: Icons.public,
                            title: 'Online Directory',
                            subtitle:
                                'Retrieve and synchronize online users',
                            onTap: openOnlineDirectory,
                          ),

                          actionCard(
                            icon: Icons.refresh,
                            title: 'Refresh Dashboard',
                            subtitle:
                                'Refresh student statistics and API data',
                            onTap: refreshDashboard,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}
