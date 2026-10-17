import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/voice/voice_service.dart';

// Kept apart from voice_test.dart: its widget tests make every HTTP call return 400.
void main() {
  test('the UI language is sent to the voice server with the recording', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final bodies = <String>[];
    server.listen((req) async {
      bodies.add(String.fromCharCodes(await req.expand((b) => b).toList()));
      req.response
        ..headers.contentType = ContentType.json
        ..write('{"text": "go to soil"}');
      await req.response.close();
    });
    final wav = File('${Directory.systemTemp.path}/voice_lang_test.wav')..writeAsBytesSync([0]);
    final voice = HttpVoiceService('http://127.0.0.1:${server.port}');

    expect(await voice.transcribe(wav, lang: 'en'), 'go to soil');
    expect(bodies.last.split('name="lang"').last.trim(), startsWith('en'));
    await voice.transcribe(wav); // no language: server default (ur) applies
    expect(bodies.last, isNot(contains('name="lang"')));

    await server.close(force: true);
    wav.deleteSync();
  });
}
