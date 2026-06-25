import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrScanService {
  OcrScanService() : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  Future<String> extractText(String imagePath) async {
    final input = InputImage.fromFilePath(imagePath);
    final recognized = await _recognizer.processImage(input);
    return recognized.text;
  }

  Future<void> dispose() async {
    await _recognizer.close();
  }
}
