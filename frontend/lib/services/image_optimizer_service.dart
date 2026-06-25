import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';

class ImageOptimizerService {
  Future<String> toWebpCompressed(String sourcePath) async {
    final tempDir = Directory.systemTemp;
    final outputPath = '${tempDir.path}${Platform.pathSeparator}tiendala_${DateTime.now().millisecondsSinceEpoch}.webp';

    final compressed = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      outputPath,
      format: CompressFormat.webp,
      quality: 75,
      minWidth: 1280,
      minHeight: 1280,
      keepExif: false,
    );

    return compressed?.path ?? sourcePath;
  }

  Future<String> toJpgForOcr(String sourcePath) async {
    final tempDir = Directory.systemTemp;
    final outputPath = '${tempDir.path}${Platform.pathSeparator}tiendala_ocr_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final compressed = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      outputPath,
      format: CompressFormat.jpeg,
      quality: 92,
      minWidth: 1800,
      minHeight: 1800,
      keepExif: false,
    );

    return compressed?.path ?? sourcePath;
  }
}
