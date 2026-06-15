import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pulse_hear/util/app_constants.dart';

/// Calls Microsoft Azure Speech Service to synthesise text to MP3.
/// Used exclusively by the Text-to-Speech feature.
class AzureTtsService {
  static final AzureTtsService _instance = AzureTtsService._internal();
  factory AzureTtsService() => _instance;
  AzureTtsService._internal();

  // Neural voices — best quality available on Azure
  static const String _arabicVoice  = 'ar-SA-ZariyahNeural';  // female
  static const String _englishVoice = 'en-US-JennyNeural';    // female

  bool get isConfigured =>
      AppConstants.azureSpeechKey != 'YOUR_AZURE_SPEECH_KEY' &&
      AppConstants.azureSpeechKey.isNotEmpty;

  /// Synthesises [text] and writes the result to a temp MP3 file.
  /// Returns the file path on success, or null on failure.
  /// Language is auto-detected (Arabic / English).
  Future<String?> synthesizeToFile(String text) async {
    if (text.isEmpty) return null;
    if (!isConfigured) return null;

    final isArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
    final voice    = isArabic ? _arabicVoice : _englishVoice;
    final lang     = isArabic ? 'ar-SA' : 'en-US';

    final ssml = '<speak version="1.0" '
        'xmlns="http://www.w3.org/2001/10/synthesis" '
        'xml:lang="$lang">'
        '<voice name="$voice">${_escape(text)}</voice>'
        '</speak>';

    try {
      final response = await http.post(
        Uri.parse(
          'https://${AppConstants.azureSpeechRegion}'
          '.tts.speech.microsoft.com/cognitiveservices/v1',
        ),
        headers: {
          'Ocp-Apim-Subscription-Key': AppConstants.azureSpeechKey,
          'Content-Type': 'application/ssml+xml',
          'X-Microsoft-OutputFormat': 'audio-16khz-32kbitrate-mono-mp3',
        },
        body: ssml,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return await _saveToTemp(response.bodyBytes);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<String> _saveToTemp(Uint8List bytes) async {
    final dir  = await getTemporaryDirectory();
    final path = '${dir.path}/azure_tts_${DateTime.now().millisecondsSinceEpoch}.mp3';
    await File(path).writeAsBytes(bytes, flush: true);
    return path;
  }

  /// Escapes special XML characters in the text before embedding in SSML.
  String _escape(String text) => text
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
