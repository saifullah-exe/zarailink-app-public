// Every written statement in voice_eval/test_statements.csv (and the Punjabi
// recording prompts in prompts_pa.csv) must be understood as expected. Add a row
// to test_statements.csv whenever a real farmer sentence was misunderstood.
import 'package:flutter_test/flutter_test.dart';

import '../voice_eval/intent_eval.dart' show rows;
import '../voice_eval/statements_check.dart' show actual, parseExpect;

void main() {
  for (final file in ['voice_eval/test_statements.csv', 'voice_eval/prompts_pa.csv']) {
    final statements = rows(file);
    test('$file is not empty', () => expect(statements.length, greaterThan(80)));
    for (final st in statements) {
      test('${st['id']} ${st['text']}', () {
        final got = actual(st['feature']!, st['text']!);
        parseExpect(st['expect']!).forEach((key, want) => expect(got[key], want, reason: key));
      });
    }
  }
}
