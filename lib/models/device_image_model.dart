
class DeviceImageModel {
  final String path;
  final String name;
  final int size;
  final DateTime timestamp;
  final String source;

  const DeviceImageModel({
    required this.path,
    required this.name,
    required this.size,
    required this.timestamp,
    required this.source,
  });

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'name': name,
      'size': size,
      'timestamp': timestamp.toIso8601String(),
      'source': source,
    };
  }

  factory DeviceImageModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return DeviceImageModel(
      path: json['path'] as String,
      name: json['name'] as String,
      size: json['size'] as int,
      timestamp: DateTime.parse(
        json['timestamp'] as String,
      ),
      source: json['source'] as String,
    );
  }
}
