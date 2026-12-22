"""테스트 환경 자체를 확인한다."""
import pytest

from app.services import push_service
from app.tests.conftest import BACKEND, TMP, require_test_database


def test_every_migration_is_applied_to_a_throwaway_postgres(sql):
    latest = max((BACKEND / "alembic" / "versions").glob("[0-9]*.py")).name

    [applied] = sql("SELECT version_num FROM alembic_version")
    assert latest.startswith(applied["version_num"] + "_")
    assert sql("SHOW data_directory") == [{"data_directory": str(TMP / "data")}]


@pytest.mark.parametrize("url", [
    "postgresql+asyncpg://user:pw@db.example.com:5432/perchcare",
    "postgresql+asyncpg://perchcare:perchcare@localhost:5432/perchcare",
])
def test_other_databases_are_refused(url):
    with pytest.raises(pytest.exit.Exception):
        require_test_database(url)


@pytest.mark.parametrize("run", [1, 2])
def test_data_does_not_leak_between_tests(new_user, new_pet, sql, run):
    assert sql("SELECT count(*) AS n FROM users") == [{"n": 0}]
    # 마이그레이션이 넣은 기본 데이터를 지워도 다음 테스트에는 다시 있다.
    assert sql("SELECT count(*) AS n FROM breed_standards")[0]["n"] > 0
    new_pet(new_user("same@example.com"))
    sql("DELETE FROM breed_standards")


def test_users_are_separate(new_user, new_pet):
    owner, stranger = new_user(), new_user()
    pet = new_pet(owner)

    assert owner.get(f"/pets/{pet['id']}").status_code == 200
    assert stranger.get(f"/pets/{pet['id']}").status_code == 404


def test_push_is_recorded_instead_of_sent(fakes):
    assert push_service.send_push_notification("device", "제목", "본문", {"type": "x"}) is True
    assert fakes.pushes == [{"token": "device", "title": "제목", "body": "본문", "data": {"type": "x"}}]

    fakes.push_result = (False, True)
    assert push_service.send_push_notifications_batch(["device"], "제목", "본문") == (0, 1, ["device"])
