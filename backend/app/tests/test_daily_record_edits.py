"""새 앱이 하루의 기운과 메모만 저장하는 요청. 출시된 앱은 같은 줄을 통째로 다시 쓴다."""
from datetime import datetime, timedelta, timezone

import pytest

DAY = "2026-12-09"
NOW = datetime.now(timezone.utc)


def ago(**time):
    return (NOW - timedelta(**time)).isoformat()


class Day:
    """한 새의 하루 기록을 새 앱(edit)과 출시된 앱(old_save)이 저장하는 대로 다룬다."""

    def __init__(self, api, pet):
        self.api, self.url = api, f"/pets/{pet['id']}/daily-records"

    def edit(self, status=200, *, edited_at=None, **fields):
        r = self.api.patch(f"{self.url}/by-date/{DAY}", json={"edited_at": edited_at or ago(), **fields})
        assert r.status_code == status, r.text
        return r.json()

    def old_save(self, **fields):
        r = self.api.post(f"{self.url}/", json={"recorded_date": DAY, **fields})
        assert r.status_code == 201, r.text

    def values(self):
        day = self.api.get(f"{self.url}/by-date/{DAY}").json()
        return day["mood"], day["notes"], day["activity_level"]


@pytest.fixture
def day(user, pet):
    return Day(user, pet)


def test_first_edit_creates_the_day(day):
    saved = day.edit(mood="good", notes="씨앗에 관심을 보여요")
    assert (saved["recorded_date"], saved["mood"], saved["notes"]) == (DAY, "good", "씨앗에 관심을 보여요")
    assert day.values() == ("good", "씨앗에 관심을 보여요", None)


def test_only_sent_fields_change(day):
    day.old_save(mood="bad", notes="덜 먹어요", activity_level=4)
    after = (datetime.now(timezone.utc)).isoformat()
    day.edit(mood="sick", edited_at=after)
    assert day.values() == ("sick", "덜 먹어요", 4)
    day.edit(notes=None, edited_at=after)
    assert day.values() == ("sick", None, 4)


def test_late_edit_does_not_replace_a_newer_save(day):
    day.edit(mood="good", edited_at=ago(hours=5))
    day.old_save(mood="sick", activity_level=1)
    # 오프라인에서 적어 둔 것이 뒤늦게 온다. 비어 있던 메모만 채운다.
    day.edit(mood="great", notes="아침에는 잘 놀았어요", edited_at=ago(hours=3))
    assert day.values() == ("sick", "아침에는 잘 놀았어요", 1)


def test_edits_from_new_apps_keep_the_latest_whatever_the_arrival_order(day):
    day.edit(mood="good", edited_at=ago(minutes=5))
    day.edit(mood="great", edited_at=ago(hours=2))
    assert day.values()[0] == "good"
    day.edit(mood="bad", edited_at=ago(minutes=1))
    assert day.values()[0] == "bad"


def test_same_edit_sent_twice_changes_nothing(day):
    edit = {"mood": "good", "notes": "잘 놀았어요", "edited_at": ago(minutes=5)}
    assert day.edit(**edit) == day.edit(**edit)


def test_clock_ahead_does_not_block_later_saves(day):
    day.edit(mood="good", edited_at=(NOW + timedelta(days=2)).isoformat())
    day.edit(mood="bad", edited_at=datetime.now(timezone.utc).isoformat())
    assert day.values()[0] == "bad"


def test_released_app_reads_and_replaces_the_whole_day(day):
    """출시된 앱은 그날을 읽어 채운 뒤 전체를 다시 쓴다. 안 보낸 항목은 지금처럼 지워진다."""
    day.edit(mood="sick", notes="기운이 없어요")
    day.old_save(mood="good", activity_level=3)
    assert day.values() == ("good", None, 3)


@pytest.mark.parametrize("fields", [{"mood": "happy"}, {"notes": "가" * 2001}, {"edited_at": "2026-12-09T10:00:00"}])
def test_unreadable_values_are_refused(day, fields):
    day.edit(422, **fields)


# ── 지우기 ────────────────────────────────────────────────────────────

def test_cleared_field_is_not_filled_by_an_older_edit(day):
    day.edit(mood="good", notes="잘 놀았어요", edited_at=ago(hours=5))
    day.edit(mood=None, edited_at=ago(hours=1))
    day.edit(mood="great", notes="아침 메모", edited_at=ago(hours=3))
    assert day.values() == (None, "아침 메모", None)
    day.edit(mood="bad")
    assert day.values()[0] == "bad"


def test_each_field_keeps_its_own_latest_value(day):
    day.edit(notes="저녁 메모", edited_at=ago(minutes=1))
    saved = day.edit(mood="good", edited_at=ago(minutes=5))
    assert day.values() == ("good", "저녁 메모", None)
    assert saved["mood_edited_at"] < saved["notes_edited_at"] == saved["updated_at"]


def test_released_app_save_does_not_reopen_a_cleared_field(day):
    day.edit(mood="good", notes="잘 놀았어요", edited_at=ago(hours=5))
    day.edit(mood=None, edited_at=ago(hours=1))
    # 출시된 앱은 하루를 통째로 다시 쓴다. 그 앱이 적은 값은 그대로 이긴다.
    day.old_save(notes="다시 적음", activity_level=3)
    day.edit(mood="great", notes="옛 메모", edited_at=ago(hours=3))
    assert day.values() == (None, "다시 적음", 3)
    day.old_save(mood="bad", activity_level=3)
    day.edit(mood="great", edited_at=ago(hours=3))
    assert day.values()[0] == "bad"


def test_editing_one_field_does_not_make_the_other_look_newer(day, sql):
    """고친 순간이 없는 줄에서 메모만 고친 뒤, 그보다 먼저 적은 기운이 늦게 도착한다."""
    day.old_save(mood="good", notes="낮잠")
    sql("UPDATE daily_records SET updated_at = now() - interval '5 hours', mood_edited_at = NULL, notes_edited_at = NULL")
    day.edit(notes="저녁 메모", edited_at=ago(hours=1))
    day.edit(mood="bad", edited_at=ago(hours=2))
    assert day.values()[:2] == ("bad", "저녁 메모")
    day.edit(mood="great", edited_at=ago(hours=6))
    assert day.values()[0] == "bad"
