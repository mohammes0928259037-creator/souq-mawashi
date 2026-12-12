import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// اختيار صور الإعلانات ونسخها إلى مجلد التطبيق الدائم.
class ImageStore {
  static final ImagePicker _picker = ImagePicker();
  static int _seq = 0;

  static Future<List<String>> pickFromGallery({required int max}) async {
    if (max <= 0) return [];
    final files = await _picker.pickMultiImage(
      imageQuality: 75,
      maxWidth: 1600,
    );
    final result = <String>[];
    for (final f in files.take(max)) {
      result.add(await _persist(f));
    }
    return result;
  }

  static Future<String?> pickFromCamera() async {
    final f = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 75,
      maxWidth: 1600,
    );
    if (f == null) return null;
    return _persist(f);
  }

  static Future<void> deleteFiles(Iterable<String> paths) async {
    for (final p in paths) {
      try {
        final f = File(p);
        if (await f.exists()) await f.delete();
      } catch (_) {
        // تجاهل أي خطأ في الحذف
      }
    }
  }

  static Future<String> _persist(XFile file) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/listing_images');
    if (!await dir.exists()) await dir.create(recursive: true);
    final dot = file.path.lastIndexOf('.');
    final ext = dot >= 0 ? file.path.substring(dot) : '.jpg';
    final target =
        '${dir.path}/${DateTime.now().microsecondsSinceEpoch}_${_seq++}$ext';
    await file.saveTo(target);
    return target;
  }
}
