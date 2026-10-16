import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Backend voice API (SDS SI-6/SI-7). Swap [MockVoiceService] for an HTTP
/// implementation once /stt and /tts exist.
abstract class VoiceService {
  /// Transcribe a 16 kHz mono WAV to Urdu-script text. Farmers may speak Urdu or
  /// Punjabi; the app only ever shows Urdu. [lang]: 'ur' | 'en', null = auto.
  Future<String> transcribe(File audio, {String? lang});

  /// Synthesize [text]; returns a playable audio file.
  Future<File?> speak(String text, {String lang = 'ur'});
}

class MockVoiceService implements VoiceService {
  /// Set to simulate what the farmer said, e.g. 'مٹی کھولو'.
  static String nextTranscript = 'منڈی';

  @override
  Future<String> transcribe(File audio, {String? lang}) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return nextTranscript;
  }

  @override
  Future<File?> speak(String text, {String lang = 'ur'}) async => null;
}

/// Talks to voice_server (see voice_server/README.md in this repo).
class HttpVoiceService implements VoiceService {
  static const _timeout = Duration(seconds: 15);
  final String baseUrl;
  HttpVoiceService(this.baseUrl);

  @override
  Future<String> transcribe(File audio, {String? lang}) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/v1/voice/stt'))
      ..files.add(await http.MultipartFile.fromPath('audio', audio.path));
    final res = await http.Response.fromStream(await req.send().timeout(_timeout));
    if (res.statusCode != 200) throw HttpException('STT failed (${res.statusCode})');
    return (jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>)['text'] as String;
  }

  @override
  Future<File?> speak(String text, {String lang = 'ur'}) async {
    final res = await http
        .post(Uri.parse('$baseUrl/api/v1/voice/tts'),
            headers: {'Content-Type': 'application/json'}, body: jsonEncode({'text': text}))
        .timeout(_timeout);
    if (res.statusCode != 200) return null;
    final dir = await getTemporaryDirectory();
    final ext = (res.headers['content-type'] ?? '').contains('mpeg') ? 'mp3' : 'wav';
    return File('${dir.path}/tts_${DateTime.now().millisecondsSinceEpoch}.$ext')
        .writeAsBytes(res.bodyBytes);
  }
}

/// Real server when VOICE_API_URL is set in .env, otherwise the mock.
final voiceServiceProvider = Provider<VoiceService>((_) {
  final url = dotenv.isInitialized ? dotenv.env['VOICE_API_URL'] ?? '' : '';
  return url.isEmpty ? MockVoiceService() : HttpVoiceService(url.replaceAll(RegExp(r'/+$'), ''));
});

/// Speaks [text] aloud via [voice]; does nothing if speech output is unavailable
/// (mock service, server down), so callers never fail because of it.
Future<void> speakAloud(VoiceService voice, String text) async {
  File? file;
  try {
    file = await voice.speak(text);
  } catch (_) {
    return;
  }
  if (file == null) return;
  final player = AudioPlayer();
  try {
    await player.play(DeviceFileSource(file.path));
    await player.onPlayerComplete.first.timeout(const Duration(seconds: 30));
  } catch (_) {
    // playback problems are not worth interrupting the farmer for
  } finally {
    await player.dispose();
    file.delete().ignore();
  }
}
