import 'dart:io';

import 'package:path_provider/path_provider.dart';

class MistakeImageStorage {
  const MistakeImageStorage();

  Future<String> copyToLocal(File source) async {
    final appDir = await getApplicationDocumentsDirectory();
    final mistakeDir = Directory('${appDir.path}/mistakes');
    if (!await mistakeDir.exists()) {
      await mistakeDir.create(recursive: true);
    }

    final extension = source.path.split('.').last;
    final targetPath =
        '${mistakeDir.path}/mistake_${DateTime.now().millisecondsSinceEpoch}.${extension.isEmpty ? 'jpg' : extension}';
    final savedFile = await source.copy(targetPath);
    return savedFile.path;
  }
}
