"""이전 서버가 고치거나 지운 체중을 새 표(weight_measurements)에 맞춘다.

이전 서버는 weight_records만 바꾼다. 마이그레이션 023 뒤에 이전 서버가 돈 때(배포가 겹친 몇 분, 이전 코드로
되돌려 쓴 기간)가 있으면, 이전 서버가 완전히 내려간 뒤 새 서버가 요청을 받기 전에 한 번 돌린다. 새 서버는
어느 날의 측정이 바뀌면 그날의 대표값을 측정에서 다시 고른다. 먼저 요청을 받으면 이전 서버가 그날 저장한
값이 사라져 여기서 찾을 수 없다. 여러 번 돌려도 된다.

잰 값은 덮어쓰지 않고 이전 서버의 값을 '시각 모름' 측정으로 더한다. 이전 서버가 지운 날은 비운다.

실행 (backend 폴더에서, DATABASE_URL이 가리키는 DB):

    python -m scripts.align_weights                # 바뀔 날만 보여 준다
    python -m scripts.align_weights --apply FILE   # 바꾸기 전의 줄을 FILE에 남기고 고친다

FILE에는 사용자의 기록이 들어간다. 저장소 밖에 둔다. 있던 내용 뒤에 더한다.
"""
import argparse
import asyncio
import json
from pathlib import Path

from sqlalchemy import select

import app.models  # noqa: F401 — register all ORM mappers
from app.database import async_session_factory
from app.models.pet import Pet
from app.models.weight_measurement import WeightMeasurement
from app.models.weight_record import WeightRecord
from app.services import weight_service


async def run(backup: Path | None = None) -> int:
    """바뀔 날의 수를 돌려준다. [backup]을 주면 바꾸기 전의 줄을 거기에 남기고 고친다.

    새마다 따로 커밋해서 앱의 저장을 오래 막지 않는다.
    """
    total = 0
    if backup:
        backup.open("a").close()  # 남길 수 없으면 아무것도 고치지 않는다
    async with async_session_factory() as db:
        pet_ids = list(await db.scalars(select(Pet.id).order_by(Pet.id)))
    for pet_id in pet_ids:
        async with async_session_factory() as db:
            if backup:
                # 읽기 전에 잠근다. 그사이 앱이 저장한 값을 옛값으로 되돌리지 않는다.
                await weight_service.lock_weights(db, pet_id)
            changed = await weight_service.days_changed_by_old_server(db, pet_id)
            for day, record, chosen in changed:
                print(f"{pet_id} {day}: 측정 {chosen and chosen.weight} → 이전 서버 {record and record.weight}")
            if backup and changed:
                await _keep_rows(db, pet_id, [day for day, _, _ in changed], backup)
                await weight_service.follow_old_server(db, pet_id, changed)
                await db.commit()
            total += len(changed)
    print(f"{total}일을 {'맞췄다' if backup else '맞춰야 한다 (--apply로 고친다)'}")
    return total


async def _keep_rows(db, pet_id, days, backup: Path) -> None:
    """그날들의 줄 전체를 한 줄에 하나씩 JSON으로 적는다."""
    with backup.open("a") as file:
        for model in (WeightRecord, WeightMeasurement):
            table = model.__table__
            rows = await db.execute(
                select(table).where(table.c.pet_id == pet_id, table.c.recorded_date.in_(days))
                .order_by(table.c.recorded_date, table.c.created_at))
            for row in rows.mappings():
                file.write(json.dumps({"table": table.name, **row}, default=str, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--apply", metavar="FILE", type=Path,
                        help="보여 주기만 하지 않고 고친다. 바꾸기 전의 줄은 FILE에 남긴다")
    asyncio.run(run(parser.parse_args().apply))
