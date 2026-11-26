import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Backend voice API (SDS SI-6/SI-7): [HttpVoiceService], or [NoVoiceService]
/// when no server is configured.
abstract class VoiceService {
  /// Transcribe a 16 kHz mono WAV. [lang] 'ur' (default; Urdu or Punjabi speech,
  /// written in Urdu script) or 'en' (English text), from the app's UI language.
  Future<String> transcribe(File audio, {String? lang});

  /// Synthesize [text]; returns a playable audio file.
  Future<File?> speak(String text, {String lang = 'ur'});
}

/// Thrown when no voice server is configured (VOICE_API_URL missing in .env).
class VoiceNotConfigured implements Exception {}

/// Used when VOICE_API_URL is not set. Never guesses a transcript: a fixed
/// fake answer sent every command to the same screen.
class NoVoiceService implements VoiceService {
  @override
  Future<String> transcribe(File audio, {String? lang}) async => throw VoiceNotConfigured();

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
    if (lang != null) req.fields['lang'] = lang;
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

/// Real server when VOICE_API_URL is set in .env; otherwise voice input reports
/// that it is not set up.
final voiceServiceProvider = Provider<VoiceService>((_) {
  final url = dotenv.isInitialized ? dotenv.env['VOICE_API_URL'] ?? '' : '';
  return url.isEmpty ? NoVoiceService() : HttpVoiceService(url.replaceAll(RegExp(r'/+$'), ''));
});

/// Speaks [text] aloud via [voice]; with no server, a fixed Urdu reply is played
/// from the app's bundled clips (assets/voice_replies, voice_eval/intent_net/make_replies.py).
/// Never fails, so callers don't have to care whether speech output is available.
Future<void> speakAloud(VoiceService voice, String text) async {
  File? file;
  try {
    file = await voice.speak(text);
  } catch (_) {
    // server down: try the bundled clip below
  }
  final clip = file == null ? await bundledReply(text) : null;
  if (file == null && clip == null) return;
  final player = AudioPlayer();
  try {
    await player.play(file != null ? DeviceFileSource(file.path) : AssetSource('voice_replies/$clip'));
    await player.onPlayerComplete.first.timeout(const Duration(seconds: 30));
  } catch (_) {
    // playback problems are not worth interrupting the farmer for
  } finally {
    await player.dispose();
    file?.delete().ignore();
  }
}

Future<Map<String, dynamic>>? _replies;

/// File name of the bundled clip for [text], or null when there is none.
Future<String?> bundledReply(String text) async {
  try {
    _replies ??= rootBundle.loadString('assets/voice_replies/index.json').then((s) => jsonDecode(s) as Map<String, dynamic>);
    return (await _replies)![text] as String?;
  } catch (_) {
    return null;
  }
}
