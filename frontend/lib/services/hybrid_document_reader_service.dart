import 'dart:convert';
import 'dart:io';

import '../data/remote/api_client.dart';
import 'image_optimizer_service.dart';
import 'ocr_scan_service.dart';

class HybridDocumentReaderService {
  HybridDocumentReaderService({
    required ApiClient apiClient,
    ImageOptimizerService? imageOptimizerService,
    OcrScanService? ocrScanService,
  })  : _apiClient = apiClient,
        _imageOptimizerService = imageOptimizerService ?? ImageOptimizerService(),
        _ocrScanService = ocrScanService ?? OcrScanService();

  final ApiClient _apiClient;
  final ImageOptimizerService _imageOptimizerService;
  final OcrScanService _ocrScanService;

  Future<Map<String, dynamic>> parseReceiptOrList({
    required String imagePath,
    required String documentType,
    String language = 'es',
    bool includeImageForVision = true,
  }) async {
    final optimizedPath = await _imageOptimizerService.toJpgForOcr(imagePath);
    final ocrText = await _ocrScanService.extractText(optimizedPath);

    String? imageBase64;
    if (includeImageForVision) {
      final bytes = await File(optimizedPath).readAsBytes();
      imageBase64 = base64Encode(bytes);
    }

    return _apiClient.parseDocumentWithHybridAi(
      documentType: documentType,
      ocrText: ocrText,
      imageBase64: imageBase64,
      language: language,
    );
  }

  Future<void> dispose() async {
    await _ocrScanService.dispose();
  }
}
