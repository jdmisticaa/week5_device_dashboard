
import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/device_image_model.dart';
import '../services/device_image_service.dart';
import '../services/activity_log_service.dart';

import 'camera_screen.dart';
import 'gallery_screen.dart';
import 'accelerometer_screen.dart';
import 'gyroscope_screen.dart';
import 'compass_screen.dart';
import 'dashboard_screen.dart';
import 'activity_logs_screen.dart';

class DeviceDashboardScreen extends StatefulWidget {
  const DeviceDashboardScreen({super.key});

  @override
  State<DeviceDashboardScreen> createState() =>
      _DeviceDashboardScreenState();
}

class _DeviceDashboardScreenState
    extends State<DeviceDashboardScreen> {
  static const Color primaryColor = Color(0xFFB71C1C);

  final imageService = DeviceImageService();
  final logService = ActivityLogService();

  List<DeviceImageModel> images = [];
  List<Map<String, dynamic>> activityLogs = [];

  bool isLoading = true;

  int movementCount = 0;
  int rotationCount = 0;
  int directionCount = 0;

  String latestDirection = 'No data';
  String latestHeading = '--';

  double maxRotationX = 0;
  double maxRotationY = 0;
  double maxRotationZ = 0;

  DateTime? lastUpdated;

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  dynamic readJson(
    SharedPreferences prefs,
    String key,
  ) {
    try {
      final stored = prefs.getString(key);

      if (stored == null) return null;

      return jsonDecode(stored);
    } catch (_) {
      return null;
    }
  }

  Future<void> loadDashboard() async {
    try {
      final records = await imageService.getImages();
      final logs = await logService.getLogs();
      final prefs = await SharedPreferences.getInstance();

      final accelerationData = readJson(
        prefs,
        'accelerometer_records',
      );

      final gyroscopeData = readJson(
        prefs,
        'gyroscope_records',
      );

      final compassData = readJson(
        prefs,
        'compass_records',
      );

      final movementHistory = accelerationData is Map
          ? accelerationData['history']
          : null;

      final rotationHistory = gyroscopeData is Map
          ? gyroscopeData['history']
          : null;

      final compassHistory = compassData is List
          ? compassData
          : [];

      final latestCompass = compassHistory.isNotEmpty
          ? compassHistory.first
          : null;

      if (!mounted) return;

      setState(() {
        images = records;
        activityLogs = logs;

        movementCount = movementHistory is List
            ? movementHistory.length
            : 0;

        rotationCount = rotationHistory is List
            ? rotationHistory.length
            : 0;

        directionCount = compassHistory.length;

        maxRotationX = gyroscopeData is Map
            ? (gyroscopeData['maxX'] as num?)
                    ?.toDouble() ??
                0
            : 0;

        maxRotationY = gyroscopeData is Map
            ? (gyroscopeData['maxY'] as num?)
                    ?.toDouble() ??
                0
            : 0;

        maxRotationZ = gyroscopeData is Map
            ? (gyroscopeData['maxZ'] as num?)
                    ?.toDouble() ??
                0
            : 0;

        latestDirection = latestCompass is Map
            ? latestCompass['direction']?.toString() ??
                'No data'
            : 'No data';

        latestHeading = latestCompass is Map &&
                latestCompass['heading'] is num
            ? '${(latestCompass['heading'] as num).toStringAsFixed(1)}°'
            : '--';

        lastUpdated = DateTime.now();
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load dashboard: $error'),
        ),
      );
    }
  }

  Future<void> recordActivity(
    String module,
    String action,
  ) async {
    try {
      await logService.addLog(
        module: module,
        action: action,
      );
    } catch (error) {
      debugPrint('Unable to save activity: $error');
    }
  }

  Future<void> openModule(
    Widget screen,
    String module,
  ) async {
    await recordActivity(
      module,
      'Opened $module module',
    );

    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => screen,
      ),
    );

    if (!mounted) return;

    await recordActivity(
      module,
      'Returned to device dashboard',
    );

    await loadDashboard();
  }

  Future<void> openCamera() async {
    await openModule(
      const CameraScreen(),
      'Camera',
    );
  }

  Future<void> openGallery() async {
    await openModule(
      const GalleryScreen(),
      'Gallery',
    );
  }

  Future<void> openAccelerometer() async {
    await openModule(
      const AccelerometerScreen(),
      'Accelerometer',
    );
  }

  Future<void> openGyroscope() async {
    await openModule(
      const GyroscopeScreen(),
      'Gyroscope',
    );
  }

  Future<void> openCompass() async {
    await openModule(
      const CompassScreen(),
      'Compass',
    );
  }

  Future<void> openStudentManagement() async {
    await openModule(
      const DashboardScreen(),
      'Student Management',
    );
  }

  Future<void> openActivityLogs() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ActivityLogsScreen(),
      ),
    );

    if (!mounted) return;

    await loadDashboard();
  }

  String formatDate(DateTime date) {
    String two(int value) =>
        value.toString().padLeft(2, '0');

    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}:${two(date.second)}';
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 24,
        bottom: 12,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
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
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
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

  Widget statisticCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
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
            Icon(
              icon,
              size: 30,
              color: primaryColor,
            ),
            const SizedBox(height: 12),
            Text(title),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget statisticRow(
    Widget first,
    Widget second,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 8),
        Expanded(child: second),
      ],
    );
  }

  Widget sensorSummaryCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Gyroscope Maximum Rotation',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceAround,
              children: [
                sensorValue('X', maxRotationX),
                sensorValue('Y', maxRotationY),
                sensorValue('Z', maxRotationZ),
              ],
            ),

            const Divider(height: 32),

            const Icon(
              Icons.explore,
              color: primaryColor,
              size: 48,
            ),

            const SizedBox(height: 8),

            const Text('Latest Compass Direction'),

            Text(
              latestDirection,
              style: const TextStyle(
                fontSize: 30,
                color: primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text(
              latestHeading,
              style: const TextStyle(fontSize: 20),
            ),

            const SizedBox(height: 8),

            Text(
              '$directionCount saved direction records',
            ),
          ],
        ),
      ),
    );
  }

  Widget sensorValue(String axis, double value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            axis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value.toStringAsFixed(2),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ),
          const Text('rad/s'),
        ],
      ),
    );
  }

  Widget latestImageCard() {
    final latestImage =
        images.isNotEmpty ? images.first : null;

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
              'Latest Image',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            if (latestImage == null)
              Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  mainAxisAlignment:
                      MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.image_outlined,
                      size: 60,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 8),
                    Text('No saved images yet'),
                  ],
                ),
              )
            else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(latestImage.path),
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.cover,
                  errorBuilder: (
                    context,
                    error,
                    stackTrace,
                  ) {
                    return const SizedBox(
                      height: 180,
                      child: Center(
                        child: Text('Image unavailable'),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),

              Text('File Name: ${latestImage.name}'),
              Text('Source: ${latestImage.source}'),

              Text(
                'Size: ${(latestImage.size / 1024).toStringAsFixed(2)} KB',
              ),

              Text(
                'Date: ${formatDate(latestImage.timestamp)}',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget recentActivityCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            if (activityLogs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No recorded activities yet.'),
              ),

            ...activityLogs.take(3).map((log) {
              final date = DateTime.tryParse(
                log['timestamp'].toString(),
              );

              return ListTile(
                leading: const Icon(
                  Icons.history,
                  color: primaryColor,
                ),
                title: Text(
                  log['module'].toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  '${log['action']}\n'
                  '${date == null ? '' : formatDate(date)}',
                ),
                isThreeLine: true,
              );
            }),

            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: openActivityLogs,
                icon: const Icon(Icons.history),
                label: const Text('View All Activity Logs'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cameraCount = images
        .where((image) => image.source == 'Camera')
        .length;

    final galleryCount = images
        .where((image) => image.source == 'Gallery')
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Device Dashboard'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Activity Logs',
            onPressed: openActivityLogs,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Dashboard',
            onPressed: loadDashboard,
          ),
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: loadDashboard,
              child: ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Device Overview',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  const Text(
                    'Mobile Hardware and Sensor Monitoring',
                  ),

                  const SizedBox(height: 12),

                  Text(
                    lastUpdated == null
                        ? 'Not yet updated'
                        : 'Last Updated: '
                            '${formatDate(lastUpdated!)}',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(height: 20),

                  statisticRow(
                    statisticCard(
                      icon: Icons.camera_alt,
                      title: 'Captured Photos',
                      value: cameraCount.toString(),
                    ),
                    statisticCard(
                      icon: Icons.photo_library,
                      title: 'Gallery Images',
                      value: galleryCount.toString(),
                    ),
                  ),

                  const SizedBox(height: 8),

                  statisticRow(
                    statisticCard(
                      icon: Icons.sensors,
                      title: 'Movement Records',
                      value: movementCount.toString(),
                    ),
                    statisticCard(
                      icon: Icons.rotate_right,
                      title: 'Rotation Records',
                      value: rotationCount.toString(),
                    ),
                  ),

                  const SizedBox(height: 8),

                  statisticRow(
                    statisticCard(
                      icon: Icons.explore,
                      title: 'Direction Records',
                      value: directionCount.toString(),
                    ),
                    statisticCard(
                      icon: Icons.history,
                      title: 'Activity Logs',
                      value: activityLogs.length.toString(),
                    ),
                  ),

                  sectionTitle('Sensor Summary'),

                  sensorSummaryCard(),

                  sectionTitle('Image Preview'),

                  latestImageCard(),

                  sectionTitle('Device Modules'),

                  actionCard(
                    icon: Icons.camera_alt,
                    title: 'Camera Module',
                    subtitle:
                        'Capture photos and view history',
                    onTap: openCamera,
                  ),

                  actionCard(
                    icon: Icons.photo_library,
                    title: 'Gallery Module',
                    subtitle:
                        'Select images and manage gallery history',
                    onTap: openGallery,
                  ),

                  actionCard(
                    icon: Icons.sensors,
                    title: 'Accelerometer',
                    subtitle:
                        'Monitor live acceleration and movement',
                    onTap: openAccelerometer,
                  ),

                  actionCard(
                    icon: Icons.rotate_right,
                    title: 'Gyroscope',
                    subtitle:
                        'Monitor device rotation and angular velocity',
                    onTap: openGyroscope,
                  ),

                  actionCard(
                    icon: Icons.explore,
                    title: 'Compass',
                    subtitle:
                        'Monitor device heading and direction',
                    onTap: openCompass,
                  ),

                  sectionTitle('Recent Activity'),

                  recentActivityCard(),

                  sectionTitle('Previous Modules'),

                  actionCard(
                    icon: Icons.people,
                    title: 'Student Management',
                    subtitle: 'Access Week 4 features',
                    onTap: openStudentManagement,
                  ),
                ],
              ),
            ),
    );
  }
}
