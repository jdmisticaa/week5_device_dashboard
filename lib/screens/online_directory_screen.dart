
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/online_user_model.dart';
import '../services/api_service.dart';

class OnlineDirectoryScreen extends StatefulWidget {
  const OnlineDirectoryScreen({super.key});

  @override
  State<OnlineDirectoryScreen> createState() =>
      _OnlineDirectoryScreenState();
}

class _OnlineDirectoryScreenState
    extends State<OnlineDirectoryScreen> {
  final apiService = ApiService();

  List<OnlineUserModel> users = [];

  Timer? syncTimer;
  DateTime? lastUpdated;

  bool isSyncing = false;
  String syncStatus = 'Connecting...';

  static const Color primaryColor = Color(0xFFB71C1C);

  @override
  void initState() {
    super.initState();

    syncUsers();

    syncTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => syncUsers(),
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
      final records = await apiService.fetchUsers();

      if (!mounted) return;

      setState(() {
        users = records;
        lastUpdated = DateTime.now();
        syncStatus = 'Online';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        syncStatus = 'Connection failed';
      });
    } finally {
      if (mounted) {
        setState(() {
          isSyncing = false;
        });
      }
    }
  }

  String get formattedTime {
    final time = lastUpdated;

    if (time == null) return 'Not yet synchronized';

    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    final second = time.second.toString().padLeft(2, '0');

    return '$hour:$minute:$second';
  }

  Color get statusColor {
    if (isSyncing) return Colors.orange;
    if (syncStatus == 'Online') return Colors.green;

    return Colors.red;
  }

  Widget syncStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.circle,
                  color: statusColor,
                  size: 14,
                ),
                const SizedBox(width: 8),
                Text(
                  syncStatus,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Users Retrieved: ${users.length}'),
            Text('Last Updated: $formattedTime'),
            const SizedBox(height: 8),
            const Text(
              'Automatic sync every 15 seconds',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 12,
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

  Widget userCard(OnlineUserModel user) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFFCE4EC),
                  child: Icon(
                    Icons.person,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text('@${user.username}'),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text('Email: ${user.email}'),
            const SizedBox(height: 6),
            Text('Phone: ${user.phone}'),
            const SizedBox(height: 6),
            Text('Company: ${user.company}'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Online Directory'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: isSyncing ? null : syncUsers,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: syncStatusCard(),
          ),
          Expanded(
            child: users.isEmpty
                ? Center(
                    child: isSyncing
                        ? const CircularProgressIndicator()
                        : const Text(
                            'No online users retrieved.',
                          ),
                  )
                : RefreshIndicator(
                    onRefresh: syncUsers,
                    child: ListView.builder(
                      physics:
                          const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        return userCard(users[index]);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
