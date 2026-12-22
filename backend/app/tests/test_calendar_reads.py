"""캘린더가 한 달을 읽는 요청. 잠금은 앱 화면의 규칙이라 서버는 오늘 체중이 없어도 지난 기록을 준다."""
from datetime import date, timedelta
from uuid import uuid4

import pytest

TODAY = date.today()
START = (TODAY.replace(day=1) - timedelta(days=1)).replace(day=1)  # 지난달 1일
END = TODAY.replace(day=1) - timedelta(days=1)  # 지난달 말일
MONTH = {"start": str(START), "end": str(END)}


@pytest.fixture
def past_records(user, pet):
    """오늘 체중 없이, 지난달 첫날과 말일과 그 바로 바깥 날에만 기록이 있는 새."""
    base = f"/pets/{pet['id']}"
    for day in (START - timedelta(days=1), START, END):
        for path, body in {
            "weight-measurements": {"id": str(uuid4()), "weight": 38.6, "measured_time": None,
                                    "entered_at": f"{day}T21:00:00+09:00", "utc_offset_minutes": 540},
            "food-records": {"total_grams": 6, "target_grams": 0},
            "daily-records": {"mood": "good", "notes": "잘 놀았어요"},
        }.items():
            r = user.post(f"{base}/{path}/", json={"recorded_date": str(day), **body})
            assert r.status_code == 201, r.text
    return base


@pytest.mark.parametrize("path", ["weight-measurements/", "food-records/range", "daily-records/range"])
def test_past_month_is_readable_without_a_weight_today(user, past_records, path):
    r = user.get(f"{past_records}/{path}", params=MONTH)
    assert r.status_code == 200, r.text
    assert [record["recorded_date"] for record in r.json()] == [str(START), str(END)]


@pytest.mark.parametrize("path", ["weight-measurements/", "food-records/range", "daily-records/range"])
def test_other_users_cannot_read_the_month(new_user, past_records, path):
    assert new_user().get(f"{past_records}/{path}", params=MONTH).status_code in (403, 404)
