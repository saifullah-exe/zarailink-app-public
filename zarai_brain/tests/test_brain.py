"""zarai_brain: text handling, knowledge, retrieval, guard and the full
pipeline with a fake model (no model server needed)."""

import json

from brain.guard import check
from brain.llm import LLMError, extract_json, strip_think
from brain.prompts import build_messages
from brain.schemas import ChatRequest
from brain.text import crops_in, detect_lang, expand_query, is_small_talk, normalize, topics_in
from fastapi.testclient import TestClient

from conftest import WHEAT_CTX


def ask(brain, message, lang="ur", ctx=None, history=None):
    return brain.answer(ChatRequest(message=message, lang=lang, context=ctx or {}, history=history or []))


# ── text ─────────────────────────────────────────────────────────────────


def test_normalize_folds_letter_variants_and_digits():
    assert normalize("گندم۔ ") == "گندم"
    assert normalize("ي ك") == normalize("ی ک")
    assert normalize("۱۲ kg") == "12 kg"


def test_crops_in_urdu_punjabi_roman_without_false_hits():
    assert crops_in("کنک نوں پانی کدوں") == ["wheat"]
    assert crops_in("meri kapas pe sundi") == ["cotton"]
    assert crops_in("یوریا کب ڈالوں") == []  # 'آلو' must not match inside 'ڈالوں'
    assert "potato" in crops_in("آلو کو کہر سے کیسے بچائیں")


def test_topics_and_expansion():
    assert "irrigation" in topics_in("پانی کب لگاؤں")
    assert "fertilizer" in topics_in("khad kitni dalni hai")
    assert "wheat" in expand_query("kanak nu pani")
    assert detect_lang("گندم") == "ur" and detect_lang("wheat") == "en"
    assert is_small_talk("السلام علیکم") and not is_small_talk("گندم کو پانی کب لگانا ہے")


# ── knowledge + retrieval ────────────────────────────────────────────────


def test_knowledge_has_guides_calendar_and_rules(passages):
    ids = {p.id for p in passages}
    for crop in ["wheat", "rice", "cotton", "sugarcane", "maize", "potato", "tomato", "chilli", "onion", "gram", "mustard"]:
        for part in ["sowing", "irrigation", "fertilizer", "stages"]:
            assert f"cal:{crop}:{part}" in ids
    assert "rules:spray" in ids
    assert any(i.startswith("zarailink_app_guide#") for i in ids)
    cal = next(p for p in passages if p.id == "cal:wheat:sowing")
    assert "نومبر" in cal.meta["ur"] and "Nov" in cal.meta["en"]


def test_retrieval_finds_the_right_passage(make_brain):
    b, _ = make_brain()
    cases = {
        "گندم پر پیلی کنگی": ("wheat", "rust"),
        "kanak nu pani kado lana": ("wheat", "irrigation"),
        "مکئی میں لشکری سنڈی": ("maize", "armyworm"),
        "سپرے کب کریں": (None, "spray"),
        "ایپ پر فصل کیسے بیچوں": (None, "sell"),
    }
    for q, (crop, word) in cases.items():
        hits = b.retriever.search(q, k=3)
        assert hits, q
        top = " ".join(f"{h.passage.id} {h.passage.title} {h.passage.text}" for h in hits).lower()
        assert word in top, (q, [h.passage.id for h in hits])
        if crop:
            assert hits[0].passage.crop in (crop, None), (q, hits[0].passage.id)


def test_focus_crop_steers_retrieval(make_brain):
    b, _ = make_brain()
    hits = b.retriever.search("پانی کب لگاؤں", k=3, focus_crops=["cotton"])
    assert hits[0].passage.crop == "cotton"


# ── llm helpers ──────────────────────────────────────────────────────────


def test_extract_json_tolerates_think_fences_and_prose():
    assert extract_json('<think>hmm</think>{"answer": "ok"}') == {"answer": "ok"}
    assert extract_json('```json\n{"answer": "x"}\n```') == {"answer": "x"}
    assert extract_json('Sure! {"answer": "y", "key_points": ["a"]} hope it helps')["answer"] == "y"
    assert extract_json("no json") is None
    assert strip_think("<think>unfinished") == ""


def test_key_facts_carry_the_plot_soil_test():
    from brain.prompts import key_facts
    kf = key_facts({**WHEAT_CTX, "server": {"soil": {"tested_on": "2026-11-10", "overall": "Low",
                                                    "values": {"p_mgkg": {"value": 6.0, "status": "Low"}},
                                                    "fertiliser_per_acre": ["2 bags DAP", "1 bag SOP"],
                                                    "timing": "All DAP and SOP at sowing."}}})
    assert "Soil test" in kf and "2 bags DAP, 1 bag SOP" in kf and "p_mgkg 6.0 Low" in kf
    assert "Soil test" not in key_facts(WHEAT_CTX)


def test_key_facts_carry_treatments_and_soil_steps():
    """Module 3 v2 (app engine of 2026-12-04): the crop context's treatments / soil_steps reach KEY FACTS, so the
    model gives the app's medicine + dose (the dose guard reads KEY FACTS as grounding)."""
    from brain.guard import _ungrounded_doses
    from brain.prompts import key_facts
    rust = {"id": "yellow-rust_20261204", "problem": "Yellow rust", "problem_key": "yellow_rust", "kind": "fungal",
            "found_on": "2026-12-04", "source": "scan", "round": 1, "status": "active", "medicine": "Propiconazole",
            "dose": "200 ml per acre in 100 litres of water", "group": "FRAC 3", "wait_before_harvest_days": 30,
            "last_spray_allowed": "2027-03-20",
            "steps": [{"id": "spray_yellow-rust_20261204_1", "kind": "spray", "name": "Spray 1: Propiconazole",
                       "due_date": "2026-12-05", "in_days": 1, "state": "postponed", "postponed_because": "wind"},
                      {"id": "spray_yellow-rust_20261204_2", "kind": "spray", "name": "Spray 2", "state": "missed",
                       "due_date": "2026-12-20", "in_days": 16, "closed_because": "phi"}]}
    focus = {**WHEAT_CTX["focus_crop"], "treatments": [rust],
             "past_treatments": [{"problem": "Aphids", "found_on": "2026-11-20", "status": "finished"}],
             "soil_steps": [{"id": "soil_test", "kind": "soil", "name": "Soil test", "due_date": "2026-12-01",
                             "in_days": -3, "state": "overdue", "missed_deadline_by_days": 1,
                             "planned_date": "2026-11-24"}]}
    kf = key_facts({**WHEAT_CTX, "focus_crop": focus})
    assert "TREATMENT for Yellow rust" in kf and "medicine Propiconazole, dose 200 ml per acre" in kf
    assert "Spray 1: Propiconazole due 2026-12-05" in kf and "strong wind" in kf
    assert "CLOSED, do NOT do it: too close to harvest" in kf
    assert "earlier problems: Aphids (found 2026-11-20, finished)" in kf
    assert "soil steps: Soil test due 2026-12-01" in kf and "NEW date" in kf
    assert not _ungrounded_doses("Spray 200 ml Propiconazole per acre.", kf)
    assert "TREATMENT" not in key_facts(WHEAT_CTX)

def test_prompt_carries_app_map_context_and_history():
    msgs = build_messages(question="سوال", lang="ur", context=WHEAT_CTX, passages=[], history=[
        {"role": "user", "content": "پہلا سوال"}, {"role": "assistant", "content": "پہلا جواب"}])
    system = msgs[0]["content"]
    assert "ZaraiDost" in system and "Disease Detection" in system and "Soil Analysis (per farm plot" in system and "coming soon" not in system
    assert "open_disease_scan" in system and "Urdu" in system
    assert "c-wheat-1" in msgs[1]["content"]
    assert [m["role"] for m in msgs[2:]] == ["user", "assistant", "user"]


# ── guard ────────────────────────────────────────────────────────────────


def _check(reply, lang="ur", grounding=""):
    return check(reply, lang=lang, grounding=grounding, crop_ids={"c-wheat-1"}, crop_names={"wheat"},
                 source_ids={"wheat#3"})


def test_guard_rejects_wrong_script_and_empty():
    assert _check({"answer": "Spray fungicide now."}) is None
    assert _check({"answer": ""}) is None
    assert _check({"answer": "Spray now."}, lang="en") is not None


def test_guard_whitelists_actions_and_crop_ids():
    c = _check({"answer": "تصویر لیں۔", "actions": [
        {"type": "open_disease_scan", "crop": "Wheat"}, {"type": "transfer_money"},
        {"type": "open_crop_dashboard", "crop_id": "made-up"}]})
    assert [a["type"] for a in c.actions] == ["open_disease_scan", "open_crop_hub"]


def test_guard_removes_banned_pesticides():
    c = _check({"answer": "کنگی کے لیے پھپھوندی کش دوا لگائیں۔ اینڈوسلفان بھی استعمال کریں۔", "key_points": ["endosulfan spray"]})
    assert "اینڈوسلفان" not in c.answer and all("endosulfan" not in p for p in c.key_points)
    assert "banned_pesticide_removed" in c.flags


def test_guard_replaces_ungrounded_doses():
    c = _check({"answer": "یوریا 3 بوری فی ایکڑ ڈالیں۔ پانی کے ساتھ ڈالیں۔"}, grounding="About 1 bag urea per acre")
    assert "3 بوری" not in c.answer and "ungrounded_dose" in c.flags
    ok = _check({"answer": "یوریا 1 بوری فی ایکڑ ڈالیں۔"}, grounding="About 1 bag urea per acre")
    assert "1 بوری" in ok.answer and "ungrounded_dose" not in ok.flags


def test_guard_shortens_long_answers_to_key_points():
    long = " ".join(["گندم کو بروقت پانی دیں تاکہ پیداوار اچھی ہو۔"] * 30)
    c = _check({"answer": long})
    assert len(c.answer.split()) <= 150 and "shortened" in c.flags and c.key_points


# ── pipeline ─────────────────────────────────────────────────────────────


def test_llm_answer_is_checked_and_cited(make_brain):
    b, llm = make_brain({
        "answer": "بارش کی وجہ سے آج پانی نہ لگائیں۔ زمین خشک ہو تو پہلا پانی لگائیں۔",
        "key_points": ["پانی کے ساتھ یوریا 1 بوری فی ایکڑ ڈالیں۔"],
        "actions": [{"type": "open_crop_dashboard", "crop": "Wheat", "crop_id": "c-wheat-1"}],
        "follow_ups": ["کھاد کب ڈالوں؟"],
        "used_sources": ["cal:wheat:irrigation"],
        "confidence": "high",
    })
    r = ask(b, "گندم کو پانی کب لگاؤں؟", ctx=WHEAT_CTX)
    assert r.source == "llm" and r.confidence == "high"
    assert r.actions[0].crop_id == "c-wheat-1"
    assert any(s.id.startswith("cal:wheat") for s in r.sources)
    prompt = "\n".join(m["content"] for m in llm.calls[0])
    assert "c-wheat-1" in prompt and "cal:wheat:irrigation" in prompt  # context + retrieved passage


def test_bad_language_retries_then_falls_back(make_brain):
    b, llm = make_brain({"answer": "Do not water today."}, {"answer": "Still English."})
    r = ask(b, "گندم کو پانی کب لگاؤں؟", ctx=WHEAT_CTX)
    assert len(llm.calls) == 2
    assert r.source == "retrieval" and "bad_output_again" in r.flags
    assert "12" in r.answer  # rain warning from the context comes first


def test_model_down_gives_grounded_fallback_with_context(make_brain):
    b, _ = make_brain(LLMError("connection refused"))
    r = ask(b, "گندم کو پانی کب لگاؤں؟", ctx=WHEAT_CTX)
    assert r.source == "retrieval" and "llm_unavailable" in r.flags
    text = r.answer + " ".join(r.key_points)
    assert "2026-11-16" in text
    assert r.actions[0].type == "open_crop_dashboard"


def test_no_model_configured_answers_from_knowledge(make_brain):
    b, _ = make_brain()
    r = ask(b, "When should I sow wheat in Punjab?", lang="en")
    assert r.source == "retrieval" and "Nov" in (r.answer + " ".join(r.key_points))
    assert r.actions[0].type in {"open_planting_advisor", "add_crop"}


def test_unknown_question_is_honest(make_brain):
    b, _ = make_brain()
    r = ask(b, "qwxz plmk", lang="en")
    assert r.confidence == "low" and "0800-17000" in r.answer


def test_small_talk_skips_the_model(make_brain):
    b, llm = make_brain({"answer": "should not be used"})
    r = ask(b, "السلام علیکم")
    assert r.source == "rules" and not llm.calls


def test_another_crop_than_the_focus_is_answered_for_that_crop(make_brain):
    b, _ = make_brain(LLMError("down"))
    r = ask(b, "کپاس کو پانی کب لگاؤں؟", ctx=WHEAT_CTX)
    assert "2026-11-16" not in r.answer  # that date is the wheat's
    assert any("cotton" in s.id for s in r.sources)


# ── http ─────────────────────────────────────────────────────────────────


def test_http_api_and_key(monkeypatch, make_brain):
    import app as app_module

    b, _ = make_brain()
    monkeypatch.setattr(app_module, "_brain", b)
    client = TestClient(app_module.app)
    assert client.get("/health").json()["passages"] > 100
    r = client.post("/api/v1/assistant/chat", json={"message": "سپرے کب کریں", "lang": "ur"})
    assert r.status_code == 200 and r.json()["answer"]
    assert client.post("/api/v1/assistant/chat", json={"message": "   "}).status_code == 422
    assert client.get("/api/v1/assistant/search", params={"q": "پیلی کنگی"}).json()["hits"]

    monkeypatch.setattr(app_module, "settings", __import__("dataclasses").replace(app_module.settings, brain_key="s3cret"))
    assert client.post("/api/v1/assistant/chat", json={"message": "hi"}).status_code == 401
    ok = client.post("/api/v1/assistant/chat", json={"message": "hi"}, headers={"X-Brain-Key": "s3cret"})
    assert ok.status_code == 200


def test_gemini_gets_the_reply_schema_no_thinking_and_skips_a_dead_key():
    """2026-12-04: the hosted model is Gemini (free tier). It invents its own JSON keys unless given the schema,
    and LLM_API_KEY may list several keys: one out of quota / busy / refused is skipped."""
    import httpx
    from brain.llm import OpenAICompatible
    seen = []

    def handler(req: httpx.Request) -> httpx.Response:
        body = json.loads(req.content)
        key = req.headers["authorization"].split()[-1]
        seen.append((key, body))
        if key == "k1":
            return httpx.Response(429, json={"error": {"message": "quota"}})
        return httpx.Response(200, json={"model": body["model"], "choices": [{"message": {"content": '{"answer": "ok"}'}}]})

    m = OpenAICompatible("https://x/v1", "gemini-3.1-flash-lite", "k1, k2", client=httpx.Client(transport=httpx.MockTransport(handler)))
    assert m.chat([{"role": "user", "content": "hi"}]).text == '{"answer": "ok"}'
    assert [k for k, _ in seen] == ["k1", "k2"]
    body = seen[-1][1]
    assert body["reasoning_effort"] == "none" and body["response_format"]["type"] == "json_schema"
    assert "answer" in body["response_format"]["json_schema"]["schema"]["required"]
    m.chat([{"role": "user", "content": "again"}])
    assert seen[-1][0] == "k2"                                    # sticks to the key that works
    seen.clear()
    q = OpenAICompatible("https://x/v1", "qwen3:8b", "none", client=httpx.Client(transport=httpx.MockTransport(handler)))
    q.chat([{"role": "user", "content": "hi"}])
    assert seen[-1][1]["response_format"] == {"type": "json_object"}   # self-hosted path unchanged


def test_the_farmers_name_and_phone_never_reach_the_model():
    from brain.prompts import build_messages
    ctx = {**WHEAT_CTX, "user": {"name": "Ahmad Ali", "phone": "+923001234567", "province": "Punjab"},
           "server": {"profile": {"name": "Ahmad Ali", "district": "Multan"}}}
    text = json.dumps(build_messages(question="hi", lang="en", context=ctx, passages=[], history=[]), ensure_ascii=False)
    assert "Ahmad" not in text and "+92300" not in text and "Multan" in text and "Punjab" in text
    assert ctx["user"]["name"] == "Ahmad Ali"                    # the caller's context is not changed


def test_gemini_retries_a_stalled_or_busy_request_within_the_budget():
    import httpx
    from brain.llm import LLMError, OpenAICompatible
    calls = []

    def handler(req: httpx.Request) -> httpx.Response:
        calls.append(req.headers["authorization"].split()[-1])
        if len(calls) == 1:
            raise httpx.ReadTimeout("stalled")
        return httpx.Response(200, json={"choices": [{"message": {"content": '{"answer": "ok"}'}}]})

    m = OpenAICompatible("https://x/v1", "gemini-3.1-flash-lite", "only", client=httpx.Client(transport=httpx.MockTransport(handler)))
    assert m.chat([{"role": "user", "content": "hi"}]).text == '{"answer": "ok"}' and calls == ["only", "only"]
    calls.clear()
    busy = OpenAICompatible("https://x/v1", "gemini-3.1-flash-lite", "only", client=httpx.Client(
        transport=httpx.MockTransport(lambda r: calls.append(1) or httpx.Response(503, text="busy"))))
    try:
        busy.chat([{"role": "user", "content": "hi"}])
        raise AssertionError("no error")
    except LLMError as e:
        assert "503" in str(e) and len(calls) == 2              # tried twice, then the pipeline falls back

