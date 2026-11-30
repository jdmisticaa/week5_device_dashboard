
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GyroscopeScreen extends StatefulWidget {
  const GyroscopeScreen({super.key});

  @override
  State<GyroscopeScreen> createState() => _GyroscopeScreenState();
}

class _GyroscopeScreenState extends State<GyroscopeScreen> {
  static const Color primaryColor = Color(0xFFB71C1C);
  static const String storageKey = 'gyroscope_records';

  StreamSubscription<GyroscopeEvent>? subscription;

  double x = 0;
  double y = 0;
  double z = 0;

  double maxX = 0;
  double maxY = 0;
  double maxZ = 0;

  bool isActive = false;
  bool isLoading = true;

  String sensorStatus = 'Initializing...';
  String rotationStatus = 'Waiting for readings';

  DateTime? lastRotation;
  DateTime? lastReading;

  List<Map<String, dynamic>> rotationHistory = [];

  Future<void> saveQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    initializeSensor();
  }

  Future<void> initializeSensor() async {
    await loadRecords();

    if (!mounted) return;

    startSensor();
  }

  Future<void> loadRecords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(storageKey);

      if (!mounted) return;

      if (stored != null) {
        final data = jsonDecode(stored);

        setState(() {
          maxX = (data['maxX'] as num).toDouble();
          maxY = (data['maxY'] as num).toDouble();
          maxZ = (data['maxZ'] as num).toDouble();

          rotationHistory = List<Map<String, dynamic>>.from(
            data['history'] ?? [],
          );
        });
      }
    } catch (error) {
      debugPrint('Unable to load records: $error');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> saveRecords() {
    final data = jsonEncode({
      'maxX': maxX,
      'maxY': maxY,
      'maxZ': maxZ,
      'history': rotationHistory,
    });

    saveQueue = saveQueue.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(storageKey, data);
      } catch (error) {
        debugPrint('Unable to save records: $error');
      }
    });

    return saveQueue;
  }

  void startSensor() {
    if (subscription != null) return;

    setState(() {
      sensorStatus = 'Waiting for sensor...';
    });

    subscription = gyroscopeEventStream(
      samplingPeriod: const Duration(milliseconds: 200),
    ).listen(
      (event) {
        if (!mounted) return;

        final now = DateTime.now();

        final magnitude = sqrt(
          event.x * event.x +
          event.y * event.y +
          event.z * event.z,
        );

        final rotating = magnitude > 0.5;

        bool shouldSave = false;

        setState(() {
          x = event.x;
          y = event.y;
          z = event.z;

          isActive = true;
          sensorStatus = 'Active';
          lastReading = now;

          rotationStatus =
              rotating ? 'Rotation detected' : 'Stable';

          if (x.abs() > maxX) {
            maxX = x.abs();
            shouldSave = true;
          }

          if (y.abs() > maxY) {
            maxY = y.abs();
            shouldSave = true;
          }

          if (z.abs() > maxZ) {
            maxZ = z.abs();
            shouldSave = true;
          }

          if (rotating &&
              (lastRotation == null ||
                  now.difference(lastRotation!).inSeconds >= 2)) {
            lastRotation = now;

            rotationHistory.insert(0, {
              'x': x,
              'y': y,
              'z': z,
              'timestamp': now.toIso8601String(),
            });

            if (rotationHistory.length > 100) {
              rotationHistory.removeLast();
            }

            shouldSave = true;
          }
        });

        if (shouldSave) {
          saveRecords();
        }
      },
      onError: (Object error) {
        if (!mounted) return;

        setState(() {
          subscription = null;
          isActive = false;
          sensorStatus = 'Sensor unavailable';
          rotationStatus = 'Unable to read gyroscope';
        });
      },
      cancelOnError: true,
    );
  }

  Future<void> stopSensor() async {
    await subscription?.cancel();
    subscription = null;

    if (!mounted) return;

    setState(() {
      isActive = false;
      sensorStatus = 'Paused';
      rotationStatus = 'Monitoring paused';
    });

    await saveRecords();
  }

  Future<void> resetStatistics() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Statistics?'),
        content: const Text(
          'This will clear all recorded rotation values '
          'and rotation history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await stopSensor();

    if (!mounted) return;

    setState(() {
      maxX = 0;
      maxY = 0;
      maxZ = 0;
      rotationHistory.clear();
      lastRotation = null;
    });

    await saveRecords();
  }

  String formatDate(DateTime date) {
    String two(int value) =>
        value.toString().padLeft(2, '0');

    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}:${two(date.second)}';
  }

  Widget axisCard(String axis, double value, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 16,
          ),
          child: Column(
            children: [
              Text(
                axis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value.toStringAsFixed(2),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
              const Text('rad/s'),
            ],
          ),
        ),
      ),
    );
  }

  Widget maximumTile(String axis, double value) {
    return ListTile(
      title: Text(axis),
      trailing: Text(
        '${value.toStringAsFixed(2)} rad/s',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
      ),
    );
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gyroscope'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Gyroscope Dashboard',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Monitor device rotation and angular velocity',
                ),
                const SizedBox(height: 20),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.circle,
                              size: 14,
                              color: isActive
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              sensorStatus,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          rotationStatus,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          lastReading == null
                              ? 'No readings yet'
                              : 'Last Reading: '
                                  '${formatDate(lastReading!)}',
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Live Rotation Readings',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    axisCard('X', x, Colors.red),
                    axisCard('Y', y, Colors.green),
                    axisCard('Z', z, Colors.blue),
                  ],
                ),

                const SizedBox(height: 16),

                FilledButton.icon(
                  onPressed: subscription != null
                      ? stopSensor
                      : startSensor,
                  icon: Icon(
                    subscription != null
                        ? Icons.pause
                        : Icons.play_arrow,
                  ),
                  label: Text(
                    subscription != null
                        ? 'Pause Monitoring'
                        : 'Start Monitoring',
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Maximum Recorded Values',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                Card(
                  child: Column(
                    children: [
                      maximumTile('Maximum X', maxX),
                      const Divider(height: 1),
                      maximumTile('Maximum Y', maxY),
                      const Divider(height: 1),
                      maximumTile('Maximum Z', maxZ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                OutlinedButton.icon(
                  onPressed: resetStatistics,
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reset Statistics'),
                ),

                const SizedBox(height: 24),

                Text(
                  'Rotation History (${rotationHistory.length})',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                if (rotationHistory.isEmpty)
                  const Center(
                    child: Text('No rotation recorded yet.'),
                  ),

                ...rotationHistory.map((record) {
                  final date = DateTime.parse(
                    record['timestamp'] as String,
                  );

                  return Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.rotate_right,
                        color: primaryColor,
                      ),
                      title: const Text('Rotation Detected'),
                      subtitle: Text(
                        '${formatDate(date)}\n'
                        'X: ${(record['x'] as num).toStringAsFixed(2)} | '
                        'Y: ${(record['y'] as num).toStringAsFixed(2)} | '
                        'Z: ${(record['z'] as num).toStringAsFixed(2)}',
                      ),
                      isThreeLine: true,
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
