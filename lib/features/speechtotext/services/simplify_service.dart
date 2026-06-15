import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pulse_hear/main.dart' show yamnetService;

/// Sends text to the /simplify backend endpoint (AraT5) and returns
/// the simplified string, or null on error.
class SimplifyService {
  static final SimplifyService _instance = SimplifyService._internal();
  factory SimplifyService() => _instance;
  SimplifyService._internal();

  /// Returns the simplified text on success, or a human-readable error string
  /// prefixed with `'ERROR:'` so the caller can distinguish the two cases.
  Future<String?> simplify(String text) async {
    try {
      final uri =
          Uri.parse('http://${yamnetService.serverIp}/simplify');
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'text': text}),
          )
          .timeout(const Duration(seconds: 90));

      final json = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && json['success'] == true) {
        final simplified = json['simplified'] as String?;
        return (simplified != null && simplified.isNotEmpty)
            ? simplified
            : 'ERROR:empty';
      }

      final errMsg = json['error'] as String? ?? 'Server error ${response.statusCode}';
      return 'ERROR:$errMsg';
    } on TimeoutException {
      return 'ERROR:timeout';
    } catch (e) {
      return 'ERROR:$e';
    }
  }

  /// Returns a deaf-friendly summary: short sentences, simple words, emojis.
  Future<String?> summarize(String text) async {
    try {
      final uri =
          Uri.parse('http://${yamnetService.serverIp}/summarize');
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'text': text}),
          )
          .timeout(const Duration(seconds: 90));

      final json = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && json['success'] == true) {
        final summarized = json['summarized'] as String?;
        return (summarized != null && summarized.isNotEmpty)
            ? summarized
            : 'ERROR:empty';
      }

      final errMsg = json['error'] as String? ?? 'Server error ${response.statusCode}';
      return 'ERROR:$errMsg';
    } on TimeoutException {
      return 'ERROR:timeout';
    } catch (e) {
      return 'ERROR:$e';
    }
  }
}
