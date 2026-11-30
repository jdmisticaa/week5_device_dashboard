
import 'dart:io';
import 'package:flutter/material.dart';

import '../models/device_image_model.dart';
import '../services/device_image_service.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() =>
      _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final imageService = DeviceImageService();

  List<DeviceImageModel> images = [];

  bool isBusy = false;
  bool isLoading = true;

  static const Color primaryColor = Color(0xFFB71C1C);

  @override
  void initState() {
    super.initState();
    loadImages();
  }

  Future<void> loadImages() async {
    try {
      final records = await imageService.getImages();

      if (!mounted) return;

      setState(() {
        images = records
            .where((image) => image.source == 'Camera')
            .toList();

        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load images: $error'),
        ),
      );
    }
  }

  Future<void> takePhoto() async {
    if (isBusy) return;

    setState(() => isBusy = true);

    try {
      final image = await imageService.capturePhoto();

      if (!mounted) return;

      if (image != null) {
        await loadImages();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo captured successfully!'),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Camera error: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isBusy = false);
      }
    }
  }

  String formatDate(DateTime date) {
    String two(int value) =>
        value.toString().padLeft(2, '0');

    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}:${two(date.second)}';
  }

  String formatSize(int bytes) {
    return '${(bytes / 1024).toStringAsFixed(2)} KB';
  }

  Widget imagePreview(
    DeviceImageModel image,
    double height,
  ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        File(image.path),
        width: double.infinity,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: height,
            color: Colors.grey.shade200,
            child: const Center(
              child: Text('Image unavailable'),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final latestImage =
        images.isNotEmpty ? images.first : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Camera Module'),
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
                  'Camera Dashboard',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Capture and manage device photos',
                ),

                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: isBusy ? null : takePhoto,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(
                    isBusy ? 'Processing...' : 'Take Photo',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryColor,
                    padding: const EdgeInsets.all(16),
                  ),
                ),

                const SizedBox(height: 20),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Latest Captured Image',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        if (latestImage == null)
                          Container(
                            height: 200,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius:
                                  BorderRadius.circular(12),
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
                                Text('No photo captured yet'),
                              ],
                            ),
                          )
                        else ...[
                          imagePreview(latestImage, 240),

                          const SizedBox(height: 12),

                          Text(
                            'File Name: ${latestImage.name}',
                          ),

                          Text(
                            'Size: ${formatSize(latestImage.size)}',
                          ),

                          Text(
                            'Captured: ${formatDate(latestImage.timestamp)}',
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  'Capture History (${images.length})',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                if (images.isEmpty)
                  const Text('No saved photos yet.'),

                ...images.map(
                  (image) => Card(
                    margin: const EdgeInsets.only(
                      bottom: 12,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          imagePreview(image, 160),

                          const SizedBox(height: 8),

                          Text(
                            image.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          Text(
                            formatDate(image.timestamp),
                          ),

                          Text(formatSize(image.size)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
