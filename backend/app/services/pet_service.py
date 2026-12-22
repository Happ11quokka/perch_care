from uuid import UUID
from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import joinedload
from fastapi import HTTPException, status
from app.models.ai_health_check import AiHealthCheck
from app.models.pet import Pet
from app.models.breed_standard import BreedStandard
from app.schemas.pet import PetCreate, PetUpdate
from app.services import image_cleanup_service


# 응답의 current_growth_stage가 품종을 본다.
_with_breed = joinedload(Pet.breed_standard)
_BIRTH_DETAILS = ("birth_precision", "birth_date_earliest", "birth_date_latest")


async def _validate_breed_id(db: AsyncSession, breed_id: UUID | None) -> None:
    """breed_id가 존재하면 활성 품종인지 검증."""
    if breed_id is None:
        return
    result = await db.execute(
        select(BreedStandard.id).where(
            BreedStandard.id == breed_id,
            BreedStandard.is_active == True,
        )
    )
    if result.scalar_one_or_none() is None:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=f"Invalid or inactive breed_id: {breed_id}",
        )


async def get_my_pets(db: AsyncSession, user_id: UUID) -> list[Pet]:
    result = await db.execute(
        select(Pet).options(_with_breed).where(Pet.user_id == user_id).order_by(Pet.created_at.desc())
    )
    return list(result.scalars().all())


async def get_active_pet(db: AsyncSession, user_id: UUID) -> Pet | None:
    result = await db.execute(
        select(Pet).options(_with_breed).where(Pet.user_id == user_id, Pet.is_active == True)
    )
    return result.scalar_one_or_none()


async def get_pet_by_id(db: AsyncSession, pet_id: UUID, user_id: UUID) -> Pet:
    result = await db.execute(
        select(Pet).options(_with_breed).where(Pet.id == pet_id, Pet.user_id == user_id)
    )
    pet = result.scalar_one_or_none()
    if not pet:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Pet not found")
    return pet


def _normalize_birth(fields: dict, pet: Pet | None = None) -> dict:
    """생일과 관련된 네 칸이 서로 어긋나지 않게 맞춘다. `pet`은 수정할 때만 준다."""
    precision = fields.get("birth_precision")
    if precision is not None:
        birth = fields.get("birth_date")
        return {
            **fields,
            "birth_date": birth.replace(day=1) if precision == "month" else birth,
            "birth_date_earliest": fields.get("birth_date_earliest"),
            "birth_date_latest": fields.get("birth_date_latest"),
        }
    fields = {k: v for k, v in fields.items() if k not in _BIRTH_DETAILS}
    if pet is None or pet.birth_precision is None or "birth_date" not in fields:
        return fields
    # 출시된 앱은 생일만 안다. 받은 값을 그대로 다시 보낸 것이면 그대로 두고, 바꿨으면 정확한 날짜로 본다.
    if fields["birth_date"] == pet.birth_date:
        return fields
    return {**fields, **dict.fromkeys(_BIRTH_DETAILS),
            "birth_precision": "day" if fields["birth_date"] else None}


async def create_pet(db: AsyncSession, user_id: UUID, data: PetCreate) -> Pet:
    await _validate_breed_id(db, data.breed_id)
    # Deactivate existing active pets
    await db.execute(
        update(Pet).where(Pet.user_id == user_id, Pet.is_active == True).values(is_active=False)
    )
    pet = Pet(user_id=user_id, **_normalize_birth(data.model_dump()))
    db.add(pet)
    await db.flush()
    await db.refresh(pet, ["breed_standard"])
    return pet


async def update_pet(db: AsyncSession, pet_id: UUID, user_id: UUID, data: PetUpdate) -> Pet:
    if data.breed_id is not None:
        await _validate_breed_id(db, data.breed_id)
    pet = await get_pet_by_id(db, pet_id, user_id)
    update_data = _normalize_birth(data.model_dump(exclude_unset=True), pet)
    for key, value in update_data.items():
        setattr(pet, key, value)
    await db.flush()
    await db.refresh(pet, ["breed_standard"])
    return pet


async def delete_pet(db: AsyncSession, pet_id: UUID, user_id: UUID) -> None:
    """새와 그 새의 기록, 건강 체크 사진 파일을 지운다. 되돌릴 수 없다.

    활성 새를 지우면 남은 새 중 목록의 첫 새가 활성 새가 된다.
    """
    # 잠그면 지우는 동안 저장되던 사진 결과가 아래 목록에서 빠지지 않는다.
    pet = await db.scalar(select(Pet).where(Pet.id == pet_id, Pet.user_id == user_id).with_for_update())
    if pet is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Pet not found")
    photos = (await db.scalars(select(AiHealthCheck.image_url).where(
        AiHealthCheck.pet_id == pet_id, AiHealthCheck.image_url.is_not(None)))).all()
    was_active = pet.is_active
    await db.delete(pet)
    await db.flush()
    if was_active and (remaining := await get_my_pets(db, user_id)):
        remaining[0].is_active = True
    await db.commit()
    await image_cleanup_service.delete_photos(user_id, photos)


async def set_active_pet(db: AsyncSession, pet_id: UUID, user_id: UUID) -> Pet:
    # Deactivate all
    await db.execute(
        update(Pet).where(Pet.user_id == user_id, Pet.is_active == True).values(is_active=False)
    )
    pet = await get_pet_by_id(db, pet_id, user_id)
    pet.is_active = True
    await db.flush()
    return pet
