"""보호자가 표시하는 새의 상태와 진료 표시: PUT .../health-state/care, POST .../health-state/vet-visit와
그것을 거두는 DELETE.

알림 규칙 하나하나는 docs/research/health-score-model/test_rules.py에 있다.
"""
from datetime import timedelta
from types import SimpleNamespace

import pytest

from app.services.bird_care_service import follow
from app.tests.test_health_state import FLAT, TODAY, bird, clock  # noqa: F401


def day(ago):
    return str(TODAY - timedelta(days=ago))


@pytest.fixture(autouse=True)
def today(monkeypatch):
    """표시의 "아직 오지 않은 날"도 건강 상태와 같은 오늘로 본다."""
    from datetime import datetime, timezone

    from app.schemas import health_state

    class Now(datetime):
        @classmethod
        def now(cls, tz=None):
            return datetime(2026, 12, 9, 12, tzinfo=timezone.utc)

    monkeypatch.setattr(health_state, "datetime", Now)


def care(b, state, ago=0, expect=200):
    r = b.api.put(f"{b.base}/health-state/care", json={"state": state, "since": day(ago)})
    assert r.status_code == expect, r.text
    return r.json()


def seen_by_vet(b, ago=0, expect=200):
    r = b.api.post(f"{b.base}/health-state/vet-visit", json={"date": day(ago)})
    assert r.status_code == expect, r.text
    return r.json()


def saved(sql, b):
    """누른 것을 차례대로 따라간 (상태, 며칠 전 시작, 며칠 전 끝)."""
    rows = sql("SELECT * FROM bird_care WHERE pet_id = CAST(:p AS uuid) ORDER BY created_at", p=b.base.split("/")[-1])
    return [(m.kind, *(d and (TODAY - d).days for d in (m.start, m.end)))
            for m in follow(SimpleNamespace(**r) for r in rows)]


# ── 진료받았어요 ─────────────────────────────────────────────────────

def test_a_vet_visit_ends_the_drop_and_a_new_one_alerts_again(bird):  # noqa: F811
    b = bird().weigh(*[95] * 14, 80, 80, last_ago=5)
    assert b.state()["notice"] == "big_drop"
    s = seen_by_vet(b, ago=5)
    assert (s["message"], s["notice"], s["big_weight_drop"]) == ("need_records", None, False)
    assert s["immediate_alert"]["low_days"] == 0 and s["immediate_alert"]["weight"] == 72
    assert b.weigh(80, 80, 80, 80, last_ago=1).state()["message"] == "stable"
    s = b.weigh(71).state()
    assert (s["message"], s["notice"], s["big_weight_drop"]) == ("reweigh", "big_drop_first", True)


def test_marking_the_same_day_twice_is_one_mark(bird, sql):  # noqa: F811
    b = bird().weigh(*[95] * 14, 80, 80)
    assert seen_by_vet(b) == seen_by_vet(b)
    assert saved(sql, b) == [("vet_seen", 0, 0)]


def test_the_limit_starts_from_the_weight_of_the_marked_day(bird):  # noqa: F811
    b = bird().weigh(*[95] * 14, 80, 80)
    alert = seen_by_vet(b)["immediate_alert"]
    assert (alert["weight"], alert["low_days"]) == (72, 0)


def forget(b, path, expect=200):
    r = b.api.delete(f"{b.base}/health-state/{path}")
    assert r.status_code == expect, r.text
    return r.json()


def test_a_mistaken_vet_visit_can_be_taken_back(bird, sql):  # noqa: F811
    """알림과 앱이 연결 없이 알릴 기준까지 누르기 전으로 돌아간다."""
    b = bird().weigh(*[95] * 14, 80, 80)
    before = b.state()
    assert before["visit_resets_usual"] and before["vet_visits"] == []
    marked = seen_by_vet(b)
    assert marked["vet_visits"] == [day(0)] and not marked["visit_resets_usual"]
    assert marked["immediate_alert"] != before["immediate_alert"]
    assert forget(b, f"vet-visit/{day(0)}") == before == forget(b, f"vet-visit/{day(0)}")
    assert saved(sql, b) == []


def test_a_checkup_without_an_alert_only_leaves_the_visit(bird):  # noqa: F811
    b = bird().weigh(*FLAT, 92)
    before = b.state()
    after = seen_by_vet(b)
    assert not before["visit_resets_usual"] and after.pop("vet_visits") == [day(0)] and before.pop("vet_visits") == []
    assert after == before


def test_a_low_weight_after_a_checkup_on_the_same_day_still_alerts(bird, sql):  # noqa: F811
    b = bird().weigh(*[95] * 14, last_ago=1)
    seen_by_vet(b)
    assert saved(sql, b) == [("vet_visit", 0, 0)]
    s = b.weigh(80).state()
    assert s["big_weight_drop"] and s["visit_resets_usual"]
    assert not seen_by_vet(b)["big_weight_drop"]                       # 그 알림을 보고 다시 표시했다
    assert saved(sql, b) == [("vet_seen", 0, 0)]
    assert forget(b, f"vet-visit/{day(0)}")["big_weight_drop"] and saved(sql, b) == []


def test_a_mistaken_state_can_be_taken_back(bird, sql):  # noqa: F811
    b = bird().weigh(*[95] * 14, 80, 80)
    care(b, "laying", 20)
    before = b.state()
    assert care(b, "planned_loss")["notice"] == "planned_loss"
    assert forget(b, "care") == before                                # 앞의 산란기도 이어진다
    assert saved(sql, b) == [("laying", 20, None)]
    assert forget(b, "care")["care"] is None and forget(b, "care")["care"] is None
    assert saved(sql, b) == []


def test_undoing_brings_back_exactly_what_the_mark_changed(bird, sql):  # noqa: F811
    b = bird().weigh(*[95] * 14, 80, 80)
    care(b, "laying", 2)
    care(b, "planned_loss", 10)         # 이틀 전에 시작한 산란기를 덮었다
    assert saved(sql, b) == [("planned_loss", 10, None)]
    forget(b, "care")
    assert saved(sql, b) == [("laying", 2, None)]
    care(b, "laying", 5)                # 시작한 날만 고쳤다가 거둔다
    forget(b, "care")
    assert saved(sql, b) == [("laying", 2, None)]


def test_a_state_that_had_ended_stays_ended(bird, sql):  # noqa: F811
    b = bird().weigh(*[95] * 14, 80, 80)
    care(b, "laying", 30)
    care(b, None)
    care(b, "planned_loss")             # 산란기가 끝난 바로 그날 잘못 눌렀다
    assert forget(b, "care")["care"] is None and saved(sql, b) == [("laying", 30, 0)]


def test_a_planned_loss_that_ended_can_still_be_taken_back(bird, sql):  # noqa: F811
    """어제 잘못 표시하고 오늘 "없음"으로 바꿨다. 끝난 표시까지 거둬야 알림이 돌아온다."""
    b = bird().weigh(*[95] * 14, 80, 80, last_ago=1)
    before = b.state()
    care(b, "laying", 20)
    care(b, "planned_loss", 1)
    s = care(b, None)
    assert s["notice"] is None and s["ended_care"] == [{"state": "planned_loss", "since": day(1), "until": day(0)}]
    s = forget(b, f"care/{day(1)}")
    assert (s["notice"], s["ended_care"]) == (before["notice"], []) == ("big_drop", [])
    assert saved(sql, b) == [("laying", 20, 0)]                        # "없음"은 그대로다
    forget(b, f"care/{day(20)}")
    assert b.state() == before


def test_marks_are_taken_back_in_any_order(bird, sql):  # noqa: F811
    b = bird().weigh(*FLAT)
    care(b, "laying", 30)
    care(b, "planned_loss", 20)
    care(b, "weaning", 10)
    forget(b, f"care/{day(20)}")
    assert saved(sql, b) == [("laying", 30, 10), ("weaning", 10, None)]
    forget(b, "care")
    assert saved(sql, b) == [("laying", 30, None)]


def test_only_a_recently_ended_planned_loss_is_listed(bird):  # noqa: F811
    b = bird().weigh(*FLAT)
    care(b, "laying", 90)
    care(b, "planned_loss", 60)
    assert len(care(b, None, 30)["ended_care"]) == 1
    care(b, "planned_loss", 60)
    assert care(b, None, 31)["ended_care"] == []


def test_a_lower_weight_later_on_the_marked_day_still_alerts(bird, sql):  # noqa: F811
    b = bird().weigh(*[95] * 14, 84, 84)
    assert not seen_by_vet(b)["big_weight_drop"]
    s = b.weigh(75).state()
    assert s["big_weight_drop"] and s["change_from_usual"] == pytest.approx(75 / 84 - 1)
    assert not seen_by_vet(b)["big_weight_drop"] and b.weigh(75).state()["change_from_usual"] == 0
    assert saved(sql, b) == [("vet_seen", 0, 0)]


def test_a_mistyped_weight_does_not_become_the_usual_at_the_mark(bird):  # noqa: F811
    b = bird().weigh(*[95] * 14, 80, 80, last_ago=1).weigh(950)
    seen_by_vet(b)
    assert b.weigh(80).state()["change_from_usual"] == 0


def test_a_state_left_on_for_two_months_is_asked_about(bird):  # noqa: F811
    b = bird().weigh(*FLAT)
    for state, ago, asks in ("laying", 60, False), ("laying", 61, True), ("weaning", 61, True), ("planned_loss", 300, False):
        assert care(b, state, ago)["care"]["ask_ended"] == asks


# ── 알림이 견준 것 ─────────────────────────────────────────────────────

def test_slow_loss_says_the_months_and_the_percent(bird):  # noqa: F811
    b = bird()
    for ago in range(400, -1, -14):
        b.weigh(95 if ago > 180 else 95 - 12 * (180 - ago) / 180, last_ago=ago)
    s = b.state()
    assert (s["message"], s["notice"], s["change_from_usual"]) == ("changed", "lighter_than_before", None)
    assert s["compared_months"] in (6, 12) and -0.13 < s["change_from_months_ago"] < -0.08


def test_an_old_drop_says_when_it_started(bird):  # noqa: F811
    b = bird().weigh(*[95] * 5, last_ago=140)
    for ago in range(133, -1, -7):
        b.weigh(80, last_ago=ago)
    s = b.state()
    assert (s["notice"], s["dropped_on"], s["big_weight_drop"]) == ("big_drop_held", day(133), True)
    assert s["immediate_alert"]["held_weight"] == 72


def test_an_impossible_weight_is_returned_to_be_checked(bird):  # noqa: F811
    s = bird().weigh(*FLAT, 950).state()
    assert (s["message"], s["notice"], s["check_weight"]) == ("reweigh", "check_weight", {"date": day(0), "weight": 950})
    assert s["last_weight"] == 950 and not s["big_weight_drop"]


# ── 새의 상태 ─────────────────────────────────────────────────────────

def test_one_state_at_a_time(bird, sql):  # noqa: F811
    b = bird().weigh(*FLAT)
    assert b.state()["care"] is None
    assert care(b, "laying", 10)["care"] == {"state": "laying", "since": day(10), "ask_ended": False}
    assert care(b, "planned_loss", 3)["care"] == {"state": "planned_loss", "since": day(3), "ask_ended": False}
    assert saved(sql, b) == [("laying", 10, 3), ("planned_loss", 3, None)]
    assert care(b, None)["care"] is None
    assert saved(sql, b) == [("laying", 10, 3), ("planned_loss", 3, 0)]


def test_correcting_a_mark(bird, sql):  # noqa: F811
    b = bird().weigh(*FLAT)
    care(b, "laying")
    care(b, None)                       # 같은 날 거두면 없던 일이다
    assert saved(sql, b) == []
    care(b, "weaning", 10)
    care(b, "weaning", 6)               # 시작한 날만 고쳤다
    care(b, "weaning", 6)
    assert saved(sql, b) == [("weaning", 6, None)]
    care(b, "weaning", 20)
    assert saved(sql, b) == [("weaning", 20, None)]


def test_a_state_does_not_remove_the_vet_visit(bird, sql):  # noqa: F811
    b = bird().weigh(*FLAT)
    seen_by_vet(b, ago=2)
    care(b, "planned_loss", 5)
    care(b, None, 0)
    assert saved(sql, b) == [("planned_loss", 5, 0), ("vet_visit", 2, 2)]


def test_planned_loss_quiets_slow_loss_but_not_a_fast_one_or_no_energy(bird):  # noqa: F811
    slow = [95 - 0.25 * t for t in range(50)]
    b = bird().weigh(*[95] * 14, *slow, last_ago=1)
    assert b.state()["notice"] == "big_drop"
    s = care(b, "planned_loss", 50)
    assert (s["status"], s["message"], s["notice"], s["reweigh"]) == ("stable", "planned_loss", "planned_loss", False)
    s = b.weigh(73).state()             # 82.75g에서 하루 만에
    assert s["message"] == "reweigh" and s["big_weight_drop"]
    b = bird().weigh(*[95] * 14, *slow)
    care(b, "planned_loss", 50)
    s = b.feel("sick").state()
    assert (s["message"], s["notice"]) == ("changed", "no_energy")


def test_laying_keeps_alerts_and_makes_no_energy_more_urgent(bird):  # noqa: F811
    b = bird(gender="female").weigh(*[95] * 14, 80, 80)
    s = care(b, "laying", 1)
    assert (s["message"], s["notice"]) == ("changed", "big_drop")
    assert b.feel("sick").state()["notice"] == "no_energy_laying"


def test_weaning_mark_wins_over_the_age_table(bird):  # noqa: F811
    """왕관앵무는 70일부터 후속성장기로 보지만, 60일에 이유를 시작했다고 하면 그때부터다."""
    b = bird(stage=None, birth_precision="day", birth_date=day(60)).weigh(*[60] * 5)
    assert b.state()["growth_stage"] == "rapid_growth" and b.state()["notice"] == "not_gaining"
    assert care(b, "weaning", 6)["growth_stage"] == "post_growth"
    s = care(b, None)
    assert s["growth_stage"] == "post_growth" and s["notice"] is None


def test_a_week_after_weaning_five_percent_is_reported(bird):  # noqa: F811
    b = bird(stage="post_growth").weigh(*[80] * 10, last_ago=2)
    care(b, "weaning", 12)
    care(b, None, 1)
    assert b.weigh(76).state()["notice"] == "after_weaning"


# ── 막아야 하는 것 ─────────────────────────────────────────────────────

def test_other_users_and_nonsense_are_refused(bird, new_user):  # noqa: F811
    b = bird()
    stranger = new_user()
    assert stranger.put(f"{b.base}/health-state/care", json={"state": "laying", "since": day(0)}).status_code == 404
    assert stranger.post(f"{b.base}/health-state/vet-visit", json={"date": day(0)}).status_code == 404
    assert stranger.delete(f"{b.base}/health-state/care").status_code == 404
    assert stranger.delete(f"{b.base}/health-state/care/{day(0)}").status_code == 404
    assert stranger.delete(f"{b.base}/health-state/vet-visit/{day(0)}").status_code == 404
    forget(b, "vet-visit/yesterday", expect=422)
    care(b, "sick", expect=422)
    care(b, "laying", ago=-2, expect=422)
    seen_by_vet(b, ago=-2, expect=422)
    assert b.api.put(f"{b.base}/health-state/care", json={"since": day(0)}).status_code == 422


def test_a_mark_made_in_the_morning_counts_at_once(bird, user, clock):  # noqa: F811
    """한국의 아침은 UTC로 아직 어제다. 시간대를 몰라도 방금 한 표시가 바로 듣는다."""
    b = bird().weigh(*[95] * 14, 80, 80)
    clock(2026, 12, 9, 23)
    s = seen_by_vet(b, ago=-1)
    assert (s["as_of"], s["big_weight_drop"]) == ("2026-12-10", False)
    assert care(b, "laying", ago=-1)["care"] == {"state": "laying", "since": "2026-12-10", "ask_ended": False}
    user.put("/users/me/notification-settings", json={"timezone": "America/New_York"})
    s = b.state()                       # 그곳은 아직 9일이라 시작하지 않았다
    assert s["care"] is None and s["big_weight_drop"]


def test_marks_go_with_the_bird(bird, sql):  # noqa: F811
    b = bird()
    care(b, "laying")
    seen_by_vet(b)
    assert b.api.delete(b.base).status_code in (200, 204)
    assert saved(sql, b) == []
