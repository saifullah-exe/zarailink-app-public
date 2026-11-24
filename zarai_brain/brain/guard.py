"""Checks on every model answer before it reaches a farmer.

- shape: answer text, at most 4 key points, 3 follow-ups, 2 actions
- actions: only the app's whitelist; crop ids must exist in the context
- length (SDS FR3.3): over 150 words -> cut to the first sentences, the
  rest becomes key points
- language: an Urdu answer must be in Urdu script
- safety: banned / highly hazardous pesticides are removed; doses that
  appear in neither the knowledge nor the context are replaced by
  "follow the label"
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field

from .prompts import ACTIONS
from .text import normalize, script_share, word_count

# Persistent organic pollutants (Stockholm Convention Annex A/B) and highly
# hazardous products deregistered in Pakistan. Extend from the Punjab
# Agriculture Department's current banned list before deployment.
BANNED = [
    "endosulfan", "monocrotophos", "methyl parathion", "parathion", "ddt", "aldrin", "dieldrin", "endrin",
    "lindane", "chlordane", "heptachlor", "toxaphene", "mirex", "dicofol",
    "اینڈوسلفان", "مونوکروٹوفاس", "ڈی ڈی ٹی", "لنڈین", "پیراتھیان",
]
_BANNED_N = [normalize(b) for b in BANNED]

_SENT_SPLIT = re.compile(r"(?<=[.!?۔؟])\s+")
# number + unit: 2 bags, 500 ml, 1.5 کلو, ڈیڑھ بوری is not caught (no digit) on purpose
_DOSE = re.compile(
    r"(\d+(?:[.,]\d+)?)\s*(?:-|to|سے)?\s*(?:\d+(?:[.,]\d+)?)?\s*"
    r"(kg|kgs|kilo|kilogram|g\b|gram|grams|ml|millilit|litre|liter|l\b|bag|bags|"
    r"کلو|کلوگرام|گرام|ملی لیٹر|ملی|لیٹر|بوری|بوریاں|بیگ)",
    re.I,
)

LABEL_NOTE = {"ur": "مقدار کے لیے دوا کے لیبل یا زرعی افسر کی ہدایت پر عمل کریں۔",
              "en": "For the dose, follow the product label or your agriculture officer."}
BANNED_NOTE = {"ur": "ممنوعہ زہریلی دوا استعمال نہ کریں۔ زرعی افسر سے منظور شدہ دوا پوچھیں۔",
               "en": "Do not use banned pesticides. Ask your agriculture officer for an approved product."}


@dataclass
class Checked:
    answer: str
    key_points: list[str]
    actions: list[dict]
    follow_ups: list[str]
    used_sources: list[str]
    confidence: str
    flags: list[str] = field(default_factory=list)


def sentences(text: str) -> list[str]:
    return [s.strip() for s in _SENT_SPLIT.split(text.strip()) if s.strip()]


def _strings(v, n: int) -> list[str]:
    if isinstance(v, str):
        v = [v]
    if not isinstance(v, list):
        return []
    out = []
    for x in v:
        s = str(x).strip().lstrip("-•* ").strip()
        if s and s not in out:
            out.append(s)
    return out[:n]


def _has_banned(text: str) -> bool:
    n = normalize(text)
    return any(b and b in n for b in _BANNED_N)


def _ungrounded_doses(text: str, grounding: str) -> list[str]:
    g = normalize(grounding)
    out = []
    for m in _DOSE.finditer(text):
        num = m.group(1).replace(",", ".")
        if not re.search(rf"(?<![\d.]){re.escape(num)}(?![\d.])", g):
            out.append(m.group(0))
    return out


def clean_actions(raw, crop_ids: set[str], crop_names: set[str]) -> list[dict]:
    out: list[dict] = []
    if not isinstance(raw, list):
        return out
    for a in raw:
        if isinstance(a, str):
            a = {"type": a}
        if not isinstance(a, dict) or a.get("type") not in ACTIONS:
            continue
        crop = a.get("crop")
        crop = crop.strip() if isinstance(crop, str) and crop.strip().lower() not in {"", "null", "none"} else None
        if crop and crop_names and crop.lower() not in crop_names:
            crop = crop.title()  # still a crop name; the app matches case-insensitively
        cid = a.get("crop_id")
        cid = cid if isinstance(cid, str) and cid in crop_ids else None
        if a["type"] == "open_crop_dashboard" and cid is None and not crop:
            a = {"type": "open_crop_hub"}
            crop = None
        item = {"type": a["type"], "crop": crop, "crop_id": cid}
        if all(item["type"] != o["type"] for o in out):
            out.append(item)
    return out[:2]


def check(reply: dict, *, lang: str, grounding: str, crop_ids: set[str], crop_names: set[str],
          source_ids: set[str], max_words: int = 150) -> Checked | None:
    """None when the reply is unusable (empty, or the wrong language)."""
    answer = str(reply.get("answer") or "").strip()
    if not answer:
        return None
    flags: list[str] = []
    points = _strings(reply.get("key_points"), 6)
    follow = _strings(reply.get("follow_ups"), 3)

    if lang == "ur":
        ar, la = script_share(answer + " " + " ".join(points))
        if ar < 0.6:
            return None  # answered in English / Roman: the pipeline retries or falls back
    # safety: drop sentences that name a banned pesticide
    if _has_banned(answer) or any(_has_banned(p) for p in points):
        answer = " ".join(s for s in sentences(answer) if not _has_banned(s)) or BANNED_NOTE[lang]
        points = [p for p in points if not _has_banned(p)]
        points.append(BANNED_NOTE[lang])
        flags.append("banned_pesticide_removed")
    # doses must come from the knowledge or the context
    bad = _ungrounded_doses(answer + " " + " ".join(points), grounding)
    if bad:
        flags.append("ungrounded_dose")
        answer = " ".join(s for s in sentences(answer) if not _DOSE.search(s) or not _ungrounded_doses(s, grounding))
        points = [p for p in points if not _ungrounded_doses(p, grounding)]
        if LABEL_NOTE[lang] not in points:
            points.append(LABEL_NOTE[lang])
        if not answer:
            answer = LABEL_NOTE[lang]
    # FR3.3: long answers become key points
    if word_count(answer) > max_words:
        flags.append("shortened")
        sents = sentences(answer)
        head, rest = [], []
        for s in sents:
            (head if word_count(" ".join(head + [s])) <= max_words * 0.5 or not head else rest).append(s)
        answer = " ".join(head)
        if word_count(answer) > max_words:  # one giant sentence
            answer = " ".join(answer.split()[: int(max_words * 0.6)]) + " …"
        points = (rest + points)
    points = [" ".join(p.split()[:30]) for p in points][:4]

    used = [s for s in _strings(reply.get("used_sources"), 6) if s in source_ids]
    conf = str(reply.get("confidence") or "medium").lower()
    if conf not in {"high", "medium", "low"}:
        conf = "medium"
    return Checked(
        answer=answer,
        key_points=points,
        actions=clean_actions(reply.get("actions"), crop_ids, crop_names),
        follow_ups=follow,
        used_sources=used,
        confidence=conf,
        flags=flags,
    )
