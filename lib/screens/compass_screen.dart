
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CompassScreen extends StatefulWidget {
  const CompassScreen({super.key});

  @override
  State<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends State<CompassScreen> {
  static const Color primaryColor = Color(0xFFB71C1C);
  static const String storageKey = 'compass_records';

  StreamSubscription<CompassEvent>? subscription;

  double heading = 0;
  String direction = 'N';
  String sensorStatus = 'Initializing...';

  bool isActive = false;
  bool isLoading = true;

  DateTime? lastReading;
  DateTime? lastRecorded;

  String? lastDirection;

  List<Map<String, dynamic>> directionHistory = [];

  Future<void> saveQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    initializeCompass();
  }

  Future<void> initializeCompass() async {
    await loadRecords();

    if (!mounted) return;

    startCompass();
  }

  String getDirection(double degrees) {
    const directions = [
      'N', 'NE', 'E', 'SE',
      'S', 'SW', 'W', 'NW',
    ];

    final index = ((degrees + 22.5) / 45).floor() % 8;

    return directions[index];
  }

  String getFullDirection(String value) {
    const names = {
      'N': 'North',
      'NE': 'Northeast',
      'E': 'East',
      'SE': 'Southeast',
      'S': 'South',
      'SW': 'Southwest',
      'W': 'West',
      'NW': 'Northwest',
    };

    return names[value] ?? 'Unknown';
  }

  Future<void> loadRecords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(storageKey);

      if (!mounted) return;

      if (stored != null) {
        setState(() {
          directionHistory =
              List<Map<String, dynamic>>.from(
            jsonDecode(stored),
          );
        });
      }
    } catch (error) {
      debugPrint('Unable to load compass records: $error');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> saveRecords() {
    final data = jsonEncode(directionHistory);

    saveQueue = saveQueue.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();

        await prefs.setString(storageKey, data);
      } catch (error) {
        debugPrint('Unable to save compass records: $error');
      }
    });

    return saveQueue;
  }

  void startCompass() {
    if (subscription != null) return;

    final events = FlutterCompass.events;

    if (events == null) {
      setState(() {
        sensorStatus = 'Compass unavailable';
        isActive = false;
      });
      return;
    }

    setState(() {
      sensorStatus = 'Waiting for sensor...';
    });

    subscription = events.listen(
      (event) {
        if (!mounted) return;

        final value = event.heading;

        if (value == null || !value.isFinite) {
          setState(() {
            sensorStatus = 'Compass unavailable';
            isActive = false;
          });
          return;
        }

        final now = DateTime.now();
        final normalized = (value + 360) % 360;
        final newDirection = getDirection(normalized);

        bool shouldSave = false;

        setState(() {
          heading = normalized;
          direction = newDirection;
          sensorStatus = 'Active';
          isActive = true;
          lastReading = now;

          if (newDirection != lastDirection &&
              (lastRecorded == null ||
                  now.difference(lastRecorded!).inSeconds >= 2)) {
            lastDirection = newDirection;
            lastRecorded = now;

            directionHistory.insert(0, {
              'heading': heading,
              'direction': direction,
              'timestamp': now.toIso8601String(),
            });

            if (directionHistory.length > 100) {
              directionHistory.removeLast();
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
          sensorStatus = 'Sensor unavailable';
          isActive = false;
        });
      },
      cancelOnError: true,
    );
  }

  Future<void> stopCompass() async {
    await subscription?.cancel();
    subscription = null;

    if (!mounted) return;

    setState(() {
      isActive = false;
      sensorStatus = 'Paused';
    });

    await saveRecords();
  }

  Future<void> clearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Direction History?'),
        content: const Text(
          'All saved compass records will be deleted.',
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

    await stopCompass();

    if (!mounted) return;

    setState(() {
      directionHistory.clear();
      lastDirection = null;
      lastRecorded = null;
    });

    await saveRecords();
  }

  String formatDate(DateTime date) {
    String two(int value) =>
        value.toString().padLeft(2, '0');

    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}:${two(date.second)}';
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  Widget buildCompass() {
    return Center(
      child: SizedBox(
        width: 250,
        height: 250,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: primaryColor,
                  width: 3,
                ),
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest,
              ),
            ),

            const Positioned(
              top: 12,
              child: Text(
                'N',
                style: TextStyle(
                  fontSize: 22,
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const Positioned(
              bottom: 12,
              child: Text(
                'S',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const Positioned(
              right: 14,
              child: Text(
                'E',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const Positioned(
              left: 14,
              child: Text(
                'W',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            Transform.rotate(
              angle: heading * pi / 180,
              child: const Icon(
                Icons.navigation,
                size: 110,
                color: primaryColor,
              ),
            ),

            Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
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
        title: const Text('Compass'),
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
                  'Compass Dashboard',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Monitor device heading and direction',
                ),

                const SizedBox(height: 20),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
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

                        const SizedBox(height: 20),

                        buildCompass(),

                        const SizedBox(height: 20),

                        Text(
                          isActive || lastReading != null
                              ? '${heading.toStringAsFixed(1)}°'
                              : '--°',
                          style: const TextStyle(
                            fontSize: 40,
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        Text(
                          lastReading == null
                              ? 'Waiting for direction'
                              : '$direction - '
                                  '${getFullDirection(direction)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          lastReading == null
                              ? 'No readings yet'
                              : 'Last Reading: '
                                  '${formatDate(lastReading!)}',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                FilledButton.icon(
                  onPressed: subscription != null
                      ? stopCompass
                      : startCompass,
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
                  'Direction Reference',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      children: [
                        ListTile(
                          title: Text('North (N)'),
                          trailing: Text('0°'),
                        ),
                        ListTile(
                          title: Text('East (E)'),
                          trailing: Text('90°'),
                        ),
                        ListTile(
                          title: Text('South (S)'),
                          trailing: Text('180°'),
                        ),
                        ListTile(
                          title: Text('West (W)'),
                          trailing: Text('270°'),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  'Direction History (${directionHistory.length})',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                OutlinedButton.icon(
                  onPressed: clearHistory,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Clear History'),
                ),

                const SizedBox(height: 12),

                if (directionHistory.isEmpty)
                  const Center(
                    child: Text('No direction recorded yet.'),
                  ),

                ...directionHistory.map((record) {
                  final date = DateTime.parse(
                    record['timestamp'] as String,
                  );

                  final recordedDirection =
                      record['direction'] as String;

                  final recordedHeading =
                      (record['heading'] as num).toDouble();

                  return Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.explore,
                        color: primaryColor,
                      ),
                      title: Text(
                        getFullDirection(recordedDirection),
                      ),
                      subtitle: Text(formatDate(date)),
                      trailing: Text(
                        '${recordedHeading.toStringAsFixed(1)}°',
                        style: const TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
