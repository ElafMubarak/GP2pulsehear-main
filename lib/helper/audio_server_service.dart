import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class AudioServerService {
  final String serverIp;

  // Singleton instance
  static AudioServerService? _instance;

  factory AudioServerService({required String serverIp}) {
    if (_instance == null || _instance!.serverIp != serverIp) {
      _instance = AudioServerService._internal(serverIp);
    }
    return _instance!;
  }



  AudioServerService._internal(this.serverIp);

  /// Quick connectivity check — returns true if server responds within 5s
  Future<bool> ping() async {
    try {
      final uri = Uri.parse("http://$serverIp/ping");
      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Send a raw WAV file (Uint8List) directly — no conversion needed
  Future<Map<String, dynamic>?> classifyWavBytes(Uint8List wavBytes) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint("❌  ");
        return null;}
      final uri = Uri.parse("http://$serverIp/integrated-classify");
      final request = http.MultipartRequest('POST', uri);
      request.files.add(
        http.MultipartFile.fromBytes(
          'audio',
          wavBytes,
          filename: 'audio.wav',
          contentType: MediaType('audio', 'wav'), ),);
      request.fields['user_id'] = user.uid;
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30), );
      final response = await http.Response.fromStream(
        streamedResponse,
      ).timeout(const Duration(seconds: 55));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        debugPrint("Server error: ${response.statusCode} ${response.body}");
        return null;
      } } catch (e) {
      debugPrint("Error sending audio to server: $e");
      return null;}}

  /// ترسل PCM مباشر للسيرفر وتستقبل النتيجة
  Future<Map<String, dynamic>?> classifyAudio(
    Float32List pcm, {
    int sampleRate = 16000,
  }) async {
    return classifyWavBytes(_float32ToWav(pcm, sampleRate));
  }

  Uint8List _float32ToWav(Float32List pcm, int sampleRate) {
    const int numChannels = 1;
    const int bitsPerSample = 16;
    final int byteRate = sampleRate * numChannels * bitsPerSample ~/ 8;
    const int blockAlign = numChannels * bitsPerSample ~/ 8;
    final int subchunk2Size = pcm.length * 2;
    final int chunkSize = 36 + subchunk2Size;

    final bytesBuilder = BytesBuilder();

    // RIFF header
    bytesBuilder.add(utf8.encode('RIFF'));
    bytesBuilder.add(_intToBytes(chunkSize, 4));
    bytesBuilder.add(utf8.encode('WAVE'));

    // fmt subchunk
    bytesBuilder.add(utf8.encode('fmt '));
    bytesBuilder.add(_intToBytes(16, 4));
    bytesBuilder.add(_intToBytes(1, 2)); // PCM
    bytesBuilder.add(_intToBytes(numChannels, 2));
    bytesBuilder.add(_intToBytes(sampleRate, 4));
    bytesBuilder.add(_intToBytes(byteRate, 4));
    bytesBuilder.add(_intToBytes(blockAlign, 2));
    bytesBuilder.add(_intToBytes(bitsPerSample, 2));

    // data subchunk
    bytesBuilder.add(utf8.encode('data'));
    bytesBuilder.add(_intToBytes(subchunk2Size, 4));

    // PCM data
    final buffer = ByteData(subchunk2Size);
    for (int i = 0; i < pcm.length; i++) {
      int val = (pcm[i] * 32768).clamp(-32768, 32767).toInt();
      buffer.setInt16(i * 2, val, Endian.little);
    }
    bytesBuilder.add(buffer.buffer.asUint8List());

    return bytesBuilder.toBytes();
  }

  Uint8List _intToBytes(int value, int length) {
    final bytes = Uint8List(length);
    for (int i = 0; i < length; i++) {
      bytes[i] = (value >> (8 * i)) & 0xFF;
    }
    return bytes;
  }
}
