
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ActivityLogService {
  static const String storageKey = 'device_activity_logs';

  Future<List<Map<String, dynamic>>> getLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(storageKey);

    if (stored == null) return [];

    return List<Map<String, dynamic>>.from(
      jsonDecode(stored),
    );
  }

  Future<void> addLog({
    required String module,
    required String action,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final logs = await getLogs();

    logs.insert(0, {
      'module': module,
      'action': action,
      'timestamp': DateTime.now().toIso8601String(),
    });

    if (logs.length > 200) {
      logs.removeLast();
    }

    final saved = await prefs.setString(
      storageKey,
      jsonEncode(logs),
    );

    if (!saved) {
      throw Exception('Unable to save activity log');
    }
  }

  Future<void> clearLogs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }
}
