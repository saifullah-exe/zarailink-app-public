"""Evaluate ZaraiDost on evals/questions.jsonl.

    .venv\\Scripts\\python evals\\run_eval.py            retrieval only (fast, no model)
    .venv\\Scripts\\python evals\\run_eval.py --llm      full answers with the configured model

Reports retrieval hit@3 / hit@6 and MRR, and with --llm: answer language,
expected words, guard flags and latency (SDS FR3.3 asks for 5 s).
Each eval line: {"q", "lang", "expect_ids": [any of these passages], "expect_words": [...]}.
"""

from __future__ import annotations

import argparse
import dataclasses
import json
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from brain.config import load_settings  # noqa: E402
from brain.pipeline import Brain  # noqa: E402
from brain.schemas import ChatRequest  # noqa: E402
from brain.text import script_share  # noqa: E402


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--llm", action="store_true", help="also generate answers with the model")
    ap.add_argument("--file", default=str(ROOT / "evals" / "questions.jsonl"))
    ap.add_argument("--min-hit3", type=float, default=0.8, help="fail (exit 1) below this hit@3")
    args = ap.parse_args()

    settings = load_settings()
    if not args.llm:
        settings = dataclasses.replace(settings, llm_enabled=False)
    brain = Brain(settings)
    rows = [json.loads(line) for line in Path(args.file).read_text(encoding="utf-8").splitlines() if line.strip()]

    hit3 = hit6 = 0
    rr: list[float] = []
    lat: list[int] = []
    lang_ok = words_ok = 0
    for row in rows:
        hits = brain.retriever.search(row["q"], k=6)
        ids = [h.passage.id for h in hits]
        rank = next((i for i, pid in enumerate(ids) if pid in row["expect_ids"]), None)
        hit3 += rank is not None and rank < 3
        hit6 += rank is not None
        rr.append(0 if rank is None else 1 / (rank + 1))
        mark = "ok " if rank is not None and rank < 3 else ("~  " if rank is not None else "MISS")
        line = f"{mark} {row['q'][:48]:<48} -> {ids[:3]}"
        if args.llm:
            r = brain.answer(ChatRequest(message=row["q"], lang=row.get("lang", "ur")))
            lat.append(r.latency_ms)
            ar, la = script_share(r.answer)
            good_lang = (ar >= 0.6) if r.lang == "ur" else (la >= 0.6)
            lang_ok += good_lang
            want = row.get("expect_words") or []
            text = r.answer + " " + " ".join(r.key_points)
            got_words = all(w.lower() in text.lower() for w in want)
            words_ok += got_words
            line += f"\n      [{r.source} {r.latency_ms} ms lang={'ok' if good_lang else 'BAD'} " \
                    f"words={'ok' if got_words else 'MISS'} flags={','.join(r.flags) or '-'}] {r.answer[:120]}"
        print(line)

    n = len(rows)
    print(f"\nretrieval ({brain.retriever.mode}, {len(brain.passages)} passages): "
          f"hit@3 {hit3 / n:.0%}  hit@6 {hit6 / n:.0%}  MRR {statistics.mean(rr):.2f}  ({n} questions)")
    if args.llm and lat:
        p95 = sorted(lat)[max(0, int(len(lat) * 0.95) - 1)]
        print(f"answers ({settings.llm_model}): language ok {lang_ok / n:.0%}  expected words {words_ok / n:.0%}  "
              f"latency median {statistics.median(lat):.0f} ms, p95 {p95} ms, under 5 s {sum(x <= 5000 for x in lat) / n:.0%}")
    return 0 if hit3 / n >= args.min_hit3 else 1


if __name__ == "__main__":
    raise SystemExit(main())
