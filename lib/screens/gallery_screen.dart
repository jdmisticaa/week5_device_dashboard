
import 'dart:io';
import 'package:flutter/material.dart';

import '../models/device_image_model.dart';
import '../services/device_image_service.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() =>
      _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final imageService = DeviceImageService();

  List<DeviceImageModel> images = [];

  bool isLoading = true;
  bool isBusy = false;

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
            .where((image) => image.source == 'Gallery')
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

  Future<void> selectImage() async {
    if (isBusy) return;

    setState(() => isBusy = true);

    try {
      final image = await imageService.selectFromGallery();

      if (!mounted) return;

      if (image != null) {
        await loadImages();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image saved successfully!'),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gallery error: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isBusy = false);
      }
    }
  }

  Future<void> removeImage(DeviceImageModel image) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Image?'),
        content: const Text(
          'Remove this image from the app history? '
          'Your original gallery photo will not be deleted.',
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
            child: const Text(
              'Remove',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted || isBusy) return;

    setState(() => isBusy = true);

    try {
      await imageService.deleteImage(image);

      if (!mounted) return;

      await loadImages();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Image removed successfully!'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to remove image: $error'),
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
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }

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
              child: Icon(Icons.broken_image),
            ),
          );
        },
      ),
    );
  }

  Widget imageCard(DeviceImageModel image) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            imagePreview(image, 180),

            const SizedBox(height: 12),

            Text(
              image.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 4),

            Text('Size: ${formatSize(image.size)}'),

            Text('Selected: ${formatDate(image.timestamp)}'),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isBusy
                    ? null
                    : () => removeImage(image),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove Image'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recentImages = images.take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gallery Module'),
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
                  'Gallery Dashboard',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Select and manage images from your device',
                ),

                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: isBusy ? null : selectImage,
                  icon: const Icon(Icons.photo_library),
                  label: Text(
                    isBusy
                        ? 'Processing...'
                        : 'Select from Gallery',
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
                    child: Row(
                      children: [
                        const Icon(
                          Icons.collections,
                          size: 40,
                          color: primaryColor,
                        ),

                        const SizedBox(width: 16),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Total Selected Images',
                              ),

                              Text(
                                images.length.toString(),
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Last Three Selected Images',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                if (recentImages.isEmpty)
                  Container(
                    height: 150,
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
                          size: 50,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 8),
                        Text('No selected images yet'),
                      ],
                    ),
                  )
                else
                  Row(
                    children: recentImages.map((image) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Column(
                            children: [
                              imagePreview(image, 100),

                              const SizedBox(height: 6),

                              Text(
                                image.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                const SizedBox(height: 24),

                Text(
                  'Gallery History (${images.length})',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                if (images.isEmpty)
                  const Text('No saved gallery images yet.'),

                ...images.map(imageCard),
              ],
            ),
    );
  }
}
