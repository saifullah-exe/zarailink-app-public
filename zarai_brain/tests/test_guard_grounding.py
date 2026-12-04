"""Guard checks added 2026-11-28 after the qwen3:8b deep eval (evals/deep_eval.py)."""

from brain.guard import _dates, _ungrounded_doses, check

G = "Punjab (rabi): sowing from 1 Nov to 10 Dec, best until 20 Nov. Day 22: about 1 bag urea per acre. " \
    "Do not water if more than 5 mm rain. 1.5 bags DAP. next irrigation due 2026-11-30"


def _check(answer, lang="en", points=()):
    return check({"answer": answer, "key_points": list(points)}, lang=lang, grounding=G, crop_ids=set(),
                 crop_names=set(), source_ids=set())


def test_dates_all_formats():
    assert _dates("sow by 20 Nov or November 20th") == {(20, 11)}
    assert _dates("20 نومبر سے 10 دسمبر") == {(20, 11), (10, 12)}
    assert _dates("due 2026-11-30") == {(30, 11)}
    assert _dates("3 markets, 2 decide, you may 5") == set()  # words that only start like months


def test_invented_date_is_removed_grounded_kept():
    c = _check("Sow by 20 Nov. If you sowed today, irrigate on 14 Dec.")
    assert "20 Nov" in c.answer and "14 Dec" not in c.answer and "ungrounded_date" in c.flags
    assert "ungrounded_date" not in _check("Your next irrigation is on 30 November.").flags
    assert _check("Irrigate on 14 Dec.") is None  # nothing reliable left -> retry / fallback


def test_dose_needs_same_unit():
    assert _ungrounded_doses("Use 5 bags of urea", G) == ["5 bags"]  # "5 mm" does not ground "5 bags"
    assert _ungrounded_doses("1 bag urea and 1.5 bags DAP", G) == []
    assert _ungrounded_doses("۱ بوری یوریا", G) == []  # Urdu digits and unit


def test_placeholder_and_mixed_script_rejected():
    assert _check("...") is None
    assert _check('{"answer": "...", "crop": "Wheat or null"}') is None
    assert _check("کھاد کے لیے اپنی کrop دیکھیں", lang="ur") is None
    assert _check("گندم کو DAP ڈالیں", lang="ur") is not None  # a Latin word on its own is fine


def test_rain_mm_is_not_a_dose_and_leaks_are_cleaned():
    assert _ungrounded_doses("کل 14 ملی میٹر بارش متوقع ہے", G) == []   # ملی میٹر = mm of rain
    assert _ungrounded_doses("200 ملی لیٹر فی ایکڑ", G) == ["200 ملی لیٹر"]
    c = _check("The KNOWLEDGE says 1 bag urea per acre is best.")
    assert c.answer == "The recommendation is 1 bag urea per acre is best."


def test_day_and_week_counts_must_be_grounded():
    from brain.guard import _spans
    assert _spans("Day 22 and day 50, 3-4 ہفتے, دن 22") == {("22", "d"), ("50", "d"), ("3", "w"), ("4", "w")}
    c = _check("Give urea on day 22. Give the second split after 5 weeks.")
    assert "day 22" in c.answer and "5 weeks" not in c.answer and "ungrounded_number" in c.flags
    assert _check("Water every 10-14 days.") is None
