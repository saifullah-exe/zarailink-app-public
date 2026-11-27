import dataclasses
import json
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from brain.config import load_settings  # noqa: E402
from brain.llm import LLMError, LLMReply  # noqa: E402
from brain.pipeline import Brain  # noqa: E402


class FakeLLM:
    """Stands in for the model server: returns queued replies (str, dict or
    an exception) and records the messages it was sent."""

    name = "fake"

    def __init__(self, *replies):
        self.replies = list(replies)
        self.calls: list[list[dict]] = []

    def chat(self, messages, *, json_mode=True, timeout=None):
        self.calls.append(messages)
        r = self.replies.pop(0) if self.replies else LLMError("no more replies")
        if isinstance(r, Exception):
            raise r
        text = json.dumps(r, ensure_ascii=False) if isinstance(r, dict) else r
        return LLMReply(text=text, model="fake", latency_ms=5)

    def health(self):
        return {"reachable": True, "model": "fake"}


@pytest.fixture(scope="session")
def settings():
    return dataclasses.replace(load_settings(), llm_enabled=False, brain_key="", embed_model="", llm_timeout_s=20)


@pytest.fixture(scope="session")
def passages(settings):
    return Brain(settings).passages


@pytest.fixture
def make_brain(settings, passages):
    def make(*replies):
        llm = FakeLLM(*replies) if replies else None
        b = Brain(settings, llm=llm, passages=passages)
        return b, llm

    return make


WHEAT_CTX = {
    "user": {"province": "Punjab"},
    "focus_crop": {
        "crop_id": "c-wheat-1",
        "crop": "Wheat",
        "stage": "Tillering",
        "days_since_sowing": 30,
        "stage_tip": "Give the crown-root irrigation now.",
        "next_irrigation": {"name": "Crown-root irrigation", "due_date": "2026-11-16", "in_days": 0, "state": "postponed"},
        "fertiliser_due": [{"name": "Urea split 1", "due_date": "2026-11-16", "detail": "About 1 bag urea per acre"}],
        "watch_for_now": ["Yellow rust"],
    },
    "crops": [{"crop_id": "c-wheat-1", "crop": "Wheat"}, {"crop_id": "c-cotton-1", "crop": "Cotton"}],
    "weather": {"rain_next_24h_mm": 12, "days": []},
}
