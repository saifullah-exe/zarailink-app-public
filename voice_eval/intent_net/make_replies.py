"""Bundled Urdu voice replies, so voice control still talks back without a server.

  python voice_eval/intent_net/make_replies.py        (voice_server .venv; needs internet once)

Speaks every fixed reply ("{screen} کھول رہے ہیں", "کیا آپ {screen} کھولنا چاہتے ہیں؟", "say again",
"say yes or no", the offline-listing hint) with the Microsoft Urdu voice the server uses, into
assets/voice_replies/*.mp3 plus index.json (text -> file). speakAloud() plays these when the
server can't speak. test/voice_replies_test.dart fails when a reply has no clip: re-run this.
"""
import asyncio
import hashlib
import json
import re
from pathlib import Path

import edge_tts

APP = Path(__file__).resolve().parents[2]
OUT = APP / 'assets' / 'voice_replies'
VOICE = 'ur-PK-AsadNeural'  # the server's default voice
FIXED = ['say_again', 'say_yes_no', 'voice_offline_choices']


def urdu_strings() -> dict[str, str]:
    src = (APP / 'lib' / 'core' / 'l10n' / 'app_strings.dart').read_text(encoding='utf-8')
    q = r"'((?:[^'\\]|\\.)*)'"
    pattern = r"'([\w:]+)':\s*\{\s*'en':\s*" + q + r",\s*'ur':\s*" + q  # key, en, ur
    return {m.group(1): m.group(3).replace("\\'", "'") for m in re.finditer(pattern, src)}


def replies() -> list[str]:
    s = urdu_strings()
    screens = [v for k, v in s.items() if k.startswith('screen_')]
    return sorted({*(s['opening'].replace('{screen}', x) for x in screens),
                   *(s['did_you_mean'].replace('{screen}', x) for x in screens),
                   *(s[k] for k in FIXED),
                   *(v for k, v in s.items() if k.startswith('guide_'))})  # "where am I" guide per screen


async def main():
    OUT.mkdir(parents=True, exist_ok=True)
    index = {}
    for text in replies():
        name = hashlib.sha1(text.encode()).hexdigest()[:12] + '.mp3'
        if not (OUT / name).exists():
            audio = bytearray()
            async for chunk in edge_tts.Communicate(text, VOICE).stream():
                if chunk['type'] == 'audio':
                    audio += chunk['data']
            (OUT / name).write_bytes(audio)
        index[text] = name
    (OUT / 'index.json').write_text(json.dumps(index, ensure_ascii=False, indent=0), encoding='utf-8')
    print(len(index), 'replies in', OUT)


if __name__ == '__main__':
    asyncio.run(main())
