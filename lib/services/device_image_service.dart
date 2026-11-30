
import 'dart:convert';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/device_image_model.dart';

class DeviceImageService {
  final ImagePicker picker = ImagePicker();

  static const String storageKey = 'device_images';

  Future<DeviceImageModel?> capturePhoto() async {
    final image = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );

    if (image == null) return null;

    return saveImage(image, 'Camera');
  }

  Future<DeviceImageModel?> selectFromGallery() async {
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (image == null) return null;

    return saveImage(image, 'Gallery');
  }

  Future<DeviceImageModel> saveImage(
    XFile image,
    String source,
  ) async {
    final directory =
        await getApplicationDocumentsDirectory();

    final imageDirectory = Directory(
      '${directory.path}/device_images',
    );

    await imageDirectory.create(recursive: true);

    final timestamp = DateTime.now();

    final fileName =
        '${timestamp.microsecondsSinceEpoch}_${image.name}';

    final savedFile = await File(image.path).copy(
      '${imageDirectory.path}/$fileName',
    );

    final record = DeviceImageModel(
      path: savedFile.path,
      name: image.name,
      size: await savedFile.length(),
      timestamp: timestamp,
      source: source,
    );

    final images = await getImages();

    images.insert(0, record);

    await saveRecords(images);

    return record;
  }

  Future<List<DeviceImageModel>> getImages() async {
    final prefs = await SharedPreferences.getInstance();

    final records =
        prefs.getStringList(storageKey) ?? [];

    return records.map((record) {
      return DeviceImageModel.fromJson(
        jsonDecode(record) as Map<String, dynamic>,
      );
    }).toList();
  }

  Future<void> saveRecords(
    List<DeviceImageModel> images,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setStringList(
      storageKey,
      images.map((image) {
        return jsonEncode(image.toJson());
      }).toList(),
    );

    if (!saved) {
      throw Exception('Unable to save image records');
    }
  }

  Future<void> deleteImage(
    DeviceImageModel image,
  ) async {
    final images = await getImages();

    images.removeWhere(
      (record) => record.path == image.path,
    );

    await saveRecords(images);

    final file = File(image.path);

    if (await file.exists()) {
      await file.delete();
    }
  }
}
