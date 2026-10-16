// Intent accuracy of lib/core/voice/intent_router.dart.
//   dart run voice_eval/intent_eval.dart              -> upper bound: feed the reference text itself
//   dart run voice_eval/intent_eval.dart hyp.csv      -> feed STT output (file,hyp)
import 'dart:io';
import '../lib/core/voice/intent_router.dart';

/// Minimal CSV: quoted fields may contain commas and doubled quotes.
List<String> _csvLine(String line) {
  final out = <String>[];
  final cur = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final c = line[i];
    if (quoted) {
      if (c != '"') {
        cur.write(c);
      } else if (i + 1 < line.length && line[i + 1] == '"') {
        cur.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      out.add(cur.toString());
      cur.clear();
    } else {
      cur.write(c);
    }
  }
  return out..add(cur.toString());
}

/// Rows as header -> value maps.
List<Map<String, String>> rows(String path) {
  final lines = File(path).readAsLinesSync().where((l) => l.trim().isNotEmpty).toList();
  final head = _csvLine(lines.first.replaceFirst('﻿', ''));
  return [
    for (final l in lines.skip(1))
      {for (final (i, v) in _csvLine(l).indexed) if (i < head.length) head[i]: v},
  ];
}

void main(List<String> args) {
  final cmds = {for (final r in rows('voice_eval/commands.csv')) r['id']!: r};
  // (command id, condition, transcript); recordings are named {id}_{speaker}_{condition}.wav
  final hyps = args.isEmpty
      ? [for (final r in cmds.values) (r['id']!, 'reference', r['text']!)]
      : [
          for (final r in rows(args[0]))
            (
              r['file']!.split('_').first,
              r['file']!.split('.').first.split('_').skip(2).join('_'),
              r['hyp'] ?? '',
            ),
        ];
  final score = <String, List<int>>{}; // condition -> [correct, total]
  for (final (id, cond, text) in hyps) {
    final want = cmds[id]?['expected_intent'];
    if (want == null || want == 'na') continue;
    final got = matchIntent(text)?.name ?? 'none';
    for (final key in ['ALL', if (cond.isNotEmpty) cond]) {
      final s = score.putIfAbsent(key, () => [0, 0]);
      s[1]++;
      if (got == want) s[0]++;
    }
    if (got != want) print('MISS $id ($cond)  want $want  got $got  | $text');
  }
  score.forEach((k, s) =>
      print('intent accuracy ${k.padRight(10)} ${s[0]}/${s[1]} = ${(100 * s[0] / s[1]).toStringAsFixed(1)}%'));
}
