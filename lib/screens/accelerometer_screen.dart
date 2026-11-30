
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccelerometerScreen extends StatefulWidget {
  const AccelerometerScreen({super.key});

  @override
  State<AccelerometerScreen> createState() =>
      _AccelerometerScreenState();
}

class _AccelerometerScreenState
    extends State<AccelerometerScreen> {
  StreamSubscription<AccelerometerEvent>? subscription;

  static const Color primaryColor = Color(0xFFB71C1C);
  static const String storageKey = 'accelerometer_records';

  double x = 0;
  double y = 0;
  double z = 0;

  double maxX = 0;
  double maxY = 0;
  double maxZ = 0;

  bool isActive = false;
  bool isLoading = true;
  bool isSaving = false;

  String sensorStatus = 'Initializing...';
  String movementStatus = 'Waiting for readings';

  DateTime? lastMovement;
  DateTime? lastReading;

  List<Map<String, dynamic>> movementHistory = [];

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

          movementHistory =
              List<Map<String, dynamic>>.from(
            data['history'] ?? [],
          );
        });
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load records: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> saveRecords() async {
    if (isSaving) return;

    isSaving = true;

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(
        storageKey,
        jsonEncode({
          'maxX': maxX,
          'maxY': maxY,
          'maxZ': maxZ,
          'history': movementHistory,
        }),
      );
    } finally {
      isSaving = false;
    }
  }

  void startSensor() {
    if (subscription != null) return;

    setState(() {
      sensorStatus = 'Waiting for sensor...';
    });

    subscription = accelerometerEventStream(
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

        final moving = (magnitude - 9.81).abs() > 2.0;

        bool shouldSave = false;

        setState(() {
          x = event.x;
          y = event.y;
          z = event.z;

          isActive = true;
          sensorStatus = 'Active';
          lastReading = now;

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

          movementStatus =
              moving ? 'Movement detected' : 'Stable';

          if (moving &&
              (lastMovement == null ||
                  now.difference(lastMovement!).inSeconds >= 2)) {
            lastMovement = now;

            movementHistory.insert(0, {
              'x': x,
              'y': y,
              'z': z,
              'timestamp': now.toIso8601String(),
            });

            if (movementHistory.length > 100) {
              movementHistory.removeLast();
            }

            shouldSave = true;
          }
        });

        if (shouldSave) {
          persistSafely();
        }
      },
      onError: (Object error) {
        if (!mounted) return;

        setState(() {
          isActive = false;
          sensorStatus = 'Sensor unavailable';
          movementStatus = 'Unable to read sensor';
        });
      },
      cancelOnError: true,
    );
  }

  Future<void> persistSafely() async {
    try {
      await saveRecords();
    } catch (error) {
      debugPrint('Unable to save sensor records: $error');
    }
  }

  Future<void> stopSensor() async {
    await subscription?.cancel();
    subscription = null;

    if (!mounted) return;

    setState(() {
      isActive = false;
      sensorStatus = 'Paused';
      movementStatus = 'Monitoring paused';
    });

    await persistSafely();
  }

  Future<void> resetStatistics() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Statistics?'),
        content: const Text(
          'This will clear the recorded maximum values '
          'and movement history.',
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
      movementHistory.clear();
      lastMovement = null;
    });

    while (isSaving) {
      await Future<void>.delayed(
        const Duration(milliseconds: 50),
      );
    }

    await persistSafely();
  }

  String formatDate(DateTime date) {
    String two(int value) =>
        value.toString().padLeft(2, '0');

    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}:${two(date.second)}';
  }

  Widget axisCard(
    String axis,
    double value,
    Color color,
  ) {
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
              const Text('m/s²'),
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
        '${value.toStringAsFixed(2)} m/s²',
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
        title: const Text('Accelerometer'),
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
                  'Accelerometer Dashboard',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Monitor device acceleration and movement',
                ),

                const SizedBox(height: 20),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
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
                          movementStatus,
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
                  'Live Sensor Readings',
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
                  'Movement History (${movementHistory.length})',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                if (movementHistory.isEmpty)
                  const Center(
                    child: Text('No movement recorded yet.'),
                  ),

                ...movementHistory.map((record) {
                  final date = DateTime.parse(
                    record['timestamp'] as String,
                  );

                  return Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.sensors,
                        color: primaryColor,
                      ),
                      title: const Text('Movement Detected'),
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
