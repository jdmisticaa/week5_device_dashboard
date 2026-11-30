
import 'package:flutter/material.dart';
import 'screens/device_dashboard_screen.dart';

void main() {
  runApp(const SmartDeviceApp());
}

class SmartDeviceApp extends StatelessWidget {
  const SmartDeviceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LPU Smart Device Dashboard',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB71C1C),
        ),
        useMaterial3: true,
      ),
      home: const DeviceDashboardScreen(),
    );
  }
}
