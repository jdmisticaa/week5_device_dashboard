
import 'package:flutter/material.dart';
import '../services/activity_log_service.dart';

class ActivityLogsScreen extends StatefulWidget {
  const ActivityLogsScreen({super.key});

  @override
  State<ActivityLogsScreen> createState() =>
      _ActivityLogsScreenState();
}

class _ActivityLogsScreenState
    extends State<ActivityLogsScreen> {
  static const Color primaryColor = Color(0xFFB71C1C);

  final logService = ActivityLogService();

  List<Map<String, dynamic>> logs = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadLogs();
  }

  Future<void> loadLogs() async {
    try {
      final records = await logService.getLogs();

      if (!mounted) return;

      setState(() {
        logs = records;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load logs: $error')),
      );
    }
  }

  Future<void> clearLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Activity Logs?'),
        content: const Text(
          'All saved activity logs will be deleted.',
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
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await logService.clearLogs();
      await loadLogs();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to clear logs: $error')),
      );
    }
  }

  String formatDate(String timestamp) {
    final date = DateTime.tryParse(timestamp)?.toLocal();

    if (date == null) return timestamp;

    String two(int value) =>
        value.toString().padLeft(2, '0');

    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}:${two(date.second)}';
  }

  IconData getModuleIcon(String module) {
    switch (module) {
      case 'Camera':
        return Icons.camera_alt;
      case 'Gallery':
        return Icons.photo_library;
      case 'Accelerometer':
        return Icons.sensors;
      case 'Gyroscope':
        return Icons.rotate_right;
      case 'Compass':
        return Icons.explore;
      case 'Student Management':
        return Icons.people;
      default:
        return Icons.history;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Logs'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadLogs,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: logs.isEmpty ? null : clearLogs,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear Logs',
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: loadLogs,
              child: ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Device Activity History',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Total Activities: ${logs.length}'),
                  const SizedBox(height: 20),

                  if (logs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text('No recorded activities yet.'),
                      ),
                    ),

                  ...logs.map((log) {
                    final module =
                        log['module'] as String;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              const Color(0xFFFCE4EC),
                          child: Icon(
                            getModuleIcon(module),
                            color: primaryColor,
                          ),
                        ),
                        title: Text(
                          module,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${log['action']}\n'
                          '${formatDate(log['timestamp'] as String)}',
                        ),
                        isThreeLine: true,
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }
}
