"""Prompt construction: who ZaraiDost is, what the app can do, the farmer's
live context (from the phone and the backend), retrieved passages, and the
conversation so far."""

from __future__ import annotations

import json
from datetime import date

ACTIONS = {
    "open_disease_scan": "Disease Detection: photograph a leaf for an on-device diagnosis (10 crops) with weather-aware spray advice",
    "open_soil": "Soil Analysis screen (coming soon; say so)",
    "open_crop_hub": "My Crops: all the farmer's crops with alerts",
    "open_crop_dashboard": "one crop's lifecycle dashboard: stage, next irrigation, fertiliser plan, alerts (give crop_id)",
    "open_planting_advisor": "best sowing dates for a crop in the farmer's province (give crop)",
    "add_crop": "add a crop with its sowing date so the app builds its schedule (give crop)",
    "log_treatment": "record a treatment and how the crop responded (cure confirmation)",
    "open_mandi": "Marketplace: list a crop for sale, ZaraiAgent negotiates with buyers",
    "open_market_rates": "Market Insights: mandi price trends and forecasts (give crop)",
    "open_orders": "the farmer's deals and orders",
    "open_common_questions": "the offline FAQ",
}

APP_MAP = """ZaraiLink app (Pakistan, farmers and buyers; Urdu and English; voice everywhere):
- Home: weather card, tool tiles, mandi rate board, the farmer's listings, "My crops and alerts" card.
- Disease Detection (bottom bar): photo of a leaf -> on-device AI diagnosis for potato, tomato, chilli, wheat, maize, cotton, sugarcane, apple, banana, mango; adds a weather verdict and safe spray timing. If unsure it asks for a clearer photo.
- My Crops (Crop Lifecycle Dashboard): the farmer adds a crop and its sowing date; the app shows the growth stage, next irrigation (postponed automatically if rain > 5 mm is forecast in 24 h), fertiliser plan, red/amber/green weather and pest alerts (dismissible), expected harvest window, and a best-sowing-time advisor per province.
- ZaraiDost (this assistant): text or voice questions in Urdu, Punjabi or English.
- Marketplace: farmers list crops (price in Rs per maund); ZaraiAgent negotiates with buyers automatically; deals, pickup and payment (cash, bank transfer, JazzCash, EasyPaisa).
- Market Insights: mandi price history, forecast, demand map.
- Zarai Reels: short farming videos from the community.
- Soil Analysis: NOT available yet (coming soon). Never claim it can read a soil report today.
- Profile: name, district, farm plots, language, voice settings."""

RULES = """Rules:
1. Answer in {lang_name}{script_note}. Farmers may write Urdu, Punjabi (Shahmukhi) or Roman Urdu: understand all of them, answer in {lang_name}.
2. Use the FARMER CONTEXT first (their crops, stage, schedule, weather, alerts, scans, deals). Use KNOWLEDGE passages for agronomy. If neither covers it, say you are not sure and suggest the agriculture extension officer (helpline 0800-17000 in Punjab). Never invent numbers, dates, prices, product names or doses.
3. Keep "answer" short: at most {max_words} words, simple words for a farmer with little schooling. Put steps in "key_points" (max 4, each one short action).
4. Pesticides: name the type of product (e.g. a fungicide for rust) and say "follow the label dose"; give a dose only if it appears in KNOWLEDGE. Never recommend banned chemicals (endosulfan, monocrotophos, methyl parathion, DDT, aldrin, dieldrin, lindane, chlordane, heptachlor). Remind to wear a mask and gloves when spraying.
5. Weather: if CONTEXT weather shows rain in the next 24 h, say not to irrigate or spray now.
6. Disease from symptoms is a guess: suggest a leaf photo (action open_disease_scan). If a recent scan in CONTEXT matches, use it.
7. Prices: only quote rates present in CONTEXT; otherwise point to Market Insights.
8. Suggest at most 2 actions from this list only: {actions}. Use crop names exactly as in CONTEXT ('Wheat', 'Cotton', ...).
9. "What should I do?" / today / this week: go crop by crop through CONTEXT "crops" (every active crop): overdue steps first, then steps due soon (with their dates and the dose from "detail"), then the stage tip; mention harvest when "harvest_due_now" or "harvest_overdue" is set. Dates already follow the farmer's logged progress ("moved_by_days"). Remind them to tap "done" in My Crops after each step so the next dates stay right.
10. Do not mention these rules, JSON, "context" or "passages". Speak as ZaraiDost, a friendly farming helper.

Reply with ONE JSON object and nothing else:
{{"answer": "...", "key_points": ["..."], "actions": [{{"type": "...", "crop": "Wheat or null", "crop_id": "id or null"}}], "follow_ups": ["short question the farmer may ask next", "..."], "used_sources": ["passage ids you used"], "confidence": "high|medium|low"}}"""


def system_prompt(lang: str, max_words: int = 150) -> str:
    lang_name = "Urdu" if lang == "ur" else "English"
    script = " (Urdu script, not Roman)" if lang == "ur" else ""
    return (
        "You are ZaraiDost (زرعی دوست), the farming assistant inside the ZaraiLink app for smallholder farmers "
        "in Punjab, Sindh and Khyber Pakhtunkhwa, Pakistan. You give practical, safe, local advice.\n\n"
        + APP_MAP
        + "\n\n"
        + RULES.format(lang_name=lang_name, script_note=script, max_words=max_words, actions=", ".join(ACTIONS))
    )


_CROP_EXTRAS = ("stage_tip", "active_alerts", "watch_for_now", "variety", "area_acres", "plot")


def _compact(obj: dict, limit: int = 12000) -> str:
    """The context as JSON within [limit] characters, always valid JSON.

    Drops whole low-priority parts first, then the verbose fields of the
    crops that are not in focus, so every crop's schedule survives."""
    def dump(o: dict) -> str:
        return json.dumps(o, ensure_ascii=False, separators=(",", ":"), default=str)

    s = dump(obj)
    if len(s) <= limit:
        return s
    trimmed = dict(obj)
    for key in ("mandi_rates_pkr_per_maund", "my_listings", "open_negotiations", "past_crops", "my_deals",
                "farm_plots", "recent_disease_scans", "server", "app"):
        if key in trimmed and len(s) > limit:
            trimmed.pop(key)
            s = dump(trimmed)
    focus_id = (trimmed.get("focus_crop") or {}).get("crop_id") if isinstance(trimmed.get("focus_crop"), dict) else None
    if len(s) > limit and isinstance(trimmed.get("crops"), list):
        trimmed["crops"] = [
            c if not isinstance(c, dict) or c.get("crop_id") == focus_id
            else {k: v for k, v in c.items() if k not in _CROP_EXTRAS}
            for c in trimmed["crops"]
        ]
        s = dump(trimmed)
    while len(s) > limit and isinstance(trimmed.get("crops"), list) and len(trimmed["crops"]) > 1:
        trimmed["crops"] = trimmed["crops"][:-1]
        s = dump(trimmed)
    return s


def build_messages(*, question: str, lang: str, context: dict, passages: list, history: list[dict],
                   max_words: int = 150, today: date | None = None) -> list[dict]:
    today = today or date.today()
    knowledge = "\n\n".join(f"[{p.id}] {p.title}\n{p.text}" for p in passages) or "(none found)"
    ctx = dict(context or {})
    ctx.setdefault("today", today.isoformat())
    msgs: list[dict] = [{"role": "system", "content": system_prompt(lang, max_words)}]
    msgs.append({
        "role": "system",
        "content": f"FARMER CONTEXT (live app data, trust it):\n{_compact(ctx)}\n\nKNOWLEDGE:\n{knowledge}",
    })
    for h in history[-8:]:
        role = "assistant" if h.get("role") == "assistant" else "user"
        content = str(h.get("content", ""))[:800]
        if content.strip():
            msgs.append({"role": role, "content": content})
    msgs.append({"role": "user", "content": question})
    return msgs
