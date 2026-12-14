import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class CapturedPhoto {
  const CapturedPhoto._({
    this.path,
    this.cancelled = false,
    this.unavailable = false,
  });

  const CapturedPhoto.saved(String path) : this._(path: path);
  const CapturedPhoto.cancelled() : this._(cancelled: true);
  const CapturedPhoto.unavailable() : this._(unavailable: true);

  final String? path;
  final bool cancelled;
  final bool unavailable;
}

class PhotoStore {
  static Future<CapturedPhoto> pick(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1600,
      );
      if (file == null) return const CapturedPhoto.cancelled();
      final saved = await persist(file.path);
      return CapturedPhoto.saved(saved);
    } catch (_) {
      return const CapturedPhoto.unavailable();
    }
  }

  static Future<String> persist(String sourcePath) async {
    final dir = await getApplicationDocumentsDirectory();
    final photos = Directory(p.join(dir.path, 'photos'));
    if (!await photos.exists()) {
      await photos.create(recursive: true);
    }
    final ext = p.extension(sourcePath);
    final name =
        'photo_${DateTime.now().microsecondsSinceEpoch}${ext.isEmpty ? '.jpg' : ext}';
    final dest = p.join(photos.path, name);
    await File(sourcePath).copy(dest);
    return dest;
  }
}
