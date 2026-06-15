import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pulse_hear/main.dart' show yamnetService;

/// Standalone speech-to-text service.
///
/// Communicates with the dedicated `/transcribe` endpoint on the backend.
/// Completely independent of YAMNet, keyword spotting, and sound library.
class SttService {
  static final SttService _instance = SttService._internal();
  factory SttService() => _instance;
  SttService._internal();

  /// Transcribe [wavBytes] to text.
  ///
  /// [language]: 'ar' for Arabic, 'en' for English, null for auto-detect.
  ///
  /// Returns `{ "text": "...", "language": "ar"|"en", "success": true }`
  /// or `null` on network/server error.
  Future<Map<String, dynamic>?> transcribe(
    Uint8List wavBytes, {
    String? language,
  }) async {
    try {
      final uri =
          Uri.parse('http://${yamnetService.serverIp}/transcribe');
      final request = http.MultipartRequest('POST', uri);

      request.files.add(
        http.MultipartFile.fromBytes(
          'audio',
          wavBytes,
          filename: 'audio.wav',
          contentType: MediaType('audio', 'wav'),
        ),
      );

      if (language != null && language.isNotEmpty) {
        request.fields['language'] = language;
      }

      final streamed = await request.send().timeout(const Duration(seconds: 60));
      final response =
          await http.Response.fromStream(streamed).timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
