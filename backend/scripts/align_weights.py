"""이전 서버가 고치거나 지운 체중을 새 표(weight_measurements)에 맞춘다.

이전 서버는 weight_records만 바꾼다. 마이그레이션 023 뒤에 이전 서버가 돈 때(배포가 겹친 몇 분, 이전 코드로
되돌려 쓴 기간)가 있으면, 새 서버로 넘어간 직후에 한 번 돌린다. 여러 번 돌려도 된다.

실행 (backend 폴더에서, DATABASE_URL이 가리키는 DB):

    python -m scripts.align_weights           # 바뀔 날만 보여 준다
    python -m scripts.align_weights --apply   # 고친다
"""
import argparse
import asyncio

from sqlalchemy import select

import app.models  # noqa: F401 — register all ORM mappers
from app.database import async_session_factory
from app.models.pet import Pet
from app.services import weight_service


async def run(apply: bool = False) -> int:
    """바뀔(또는 바뀐) 날의 수를 돌려준다. 새마다 따로 커밋해서 앱의 저장을 오래 막지 않는다."""
    total = 0
    async with async_session_factory() as db:
        pet_ids = list(await db.scalars(select(Pet.id).order_by(Pet.id)))
    for pet_id in pet_ids:
        async with async_session_factory() as db:
            changed = await weight_service.days_changed_by_old_server(db, pet_id)
            for day, record, chosen in changed:
                print(f"{pet_id} {day}: 측정 {chosen and chosen.weight} → 이전 서버 {record and record.weight}")
            if apply and changed:
                changed_count = await weight_service.follow_old_server(db, pet_id)
                await db.commit()
                total += changed_count
            else:
                total += len(changed)
    print(f"{total}일을 {'맞췄다' if apply else '맞춰야 한다 (--apply로 고친다)'}")
    return total


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--apply", action="store_true", help="보여 주기만 하지 않고 고친다")
    asyncio.run(run(parser.parse_args().apply))
