from uuid import UUID
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.models.breed_standard import BreedStandard
from app.schemas.breed_standard import BreedStandardListItem, WeightRangeInfo

# 새 등록에서 검색 전에 보여 주는 종 (디자인 N2의 순서).
_POPULAR = ("Lovebird", "Cockatiel", "Monk Parakeet", "Budgerigar", "Green-cheeked Conure", "Sun Conure")

# 표의 이름과 다르게 흔히 부르는 이름.
_COMMON_NAMES = {
    "Lovebird": ("러브버드", "爱情鸟"),
    "Cockatiel": ("코카티엘", "鸡尾鹦鹉"),
    "Monk Parakeet": ("퀘이커", "Quaker Parrot"),
    "Budgerigar": ("잉꼬", "버저리가", "Budgie", "Parakeet"),
    "Green-cheeked Conure": ("그린칙 코뉴어", "小太阳"),
    "Sun Conure": ("썬코뉴어", "선코뉴어", "金太阳"),
    "Indian Ringneck": ("링넥", "Ring-necked Parakeet"),
    "African Grey": ("회색앵무", "灰鹦鹉"),
    "Eclectus": ("이클렉투스", "뉴기니아"),
    "Lineolated Parakeet": ("Linnie",),
}


async def get_all_breeds(db: AsyncSession, locale: str = 'en') -> list[BreedStandardListItem]:
    """Get all active breeds with localized display names."""
    result = await db.execute(
        select(BreedStandard)
        .where(BreedStandard.is_active == True)
        .order_by(BreedStandard.species_category, BreedStandard.breed_name_en)
    )
    breeds = result.scalars().all()
    return [_to_list_item(b, locale) for b in breeds]


async def get_breed_by_id(db: AsyncSession, breed_id: UUID) -> BreedStandard | None:
    result = await db.execute(select(BreedStandard).where(BreedStandard.id == breed_id))
    return result.scalar_one_or_none()


async def get_breed_by_id_localized(db: AsyncSession, breed_id: UUID, locale: str = 'en') -> BreedStandardListItem | None:
    """Get single breed with localized display name (same shape as list endpoint)."""
    breed = await get_breed_by_id(db, breed_id)
    if breed is None:
        return None
    return _to_list_item(breed, locale)


def _to_list_item(breed: BreedStandard, locale: str) -> BreedStandardListItem:
    return BreedStandardListItem(
        id=breed.id,
        display_name=_get_localized_name(breed, locale),
        species_category=breed.species_category,
        breed_variant=breed.breed_variant,
        weight_min_g=breed.weight_min_g,
        weight_ideal_min_g=breed.weight_ideal_min_g,
        weight_ideal_max_g=breed.weight_ideal_max_g,
        weight_max_g=breed.weight_max_g,
        search_names=[breed.breed_name_ko, breed.breed_name_en, breed.breed_name_zh,
                      *_COMMON_NAMES.get(breed.breed_name_en, ())],
        popular_rank=_popular_rank(breed),
    )


def _popular_rank(breed: BreedStandard) -> int | None:
    # 사랑앵무는 일반형만 바로 보여 준다. 전시형은 검색하면 나온다.
    if breed.breed_name_en not in _POPULAR or breed.breed_variant == "exhibition":
        return None
    return _POPULAR.index(breed.breed_name_en) + 1


_EXHIBITION = {"ko": "{} (전시형)", "zh": "{}（展示型）", "en": "{} (exhibition)"}


def name_for_reading(breed: BreedStandard, locale: str) -> str:
    """사람이 읽는 문서에 적는 종 이름. 앱의 BreedLabel.nameIn과 같게 적는다."""
    name = {"ko": breed.breed_name_ko, "zh": breed.breed_name_zh}.get(locale, breed.breed_name_en)
    if breed.breed_variant == "exhibition":
        return _EXHIBITION.get(locale, _EXHIBITION["en"]).format(name)
    if breed.breed_variant and breed.breed_variant != "standard":
        return f"{name} ({breed.breed_variant})"
    return name


def _get_localized_name(breed: BreedStandard, locale: str) -> str:
    """API의 display_name. 출시된 앱과 새 앱이 이 모양("이름 (standard)")에 기대므로 바꾸지 않는다."""
    locale_map = {
        'ko': breed.breed_name_ko,
        'zh': breed.breed_name_zh,
        'en': breed.breed_name_en,
    }
    name = locale_map.get(locale, breed.breed_name_en)
    if breed.breed_variant:
        return f"{name} ({breed.breed_variant})"
    return name


def calculate_absolute_weight_score(current_weight: float, breed: BreedStandard) -> float:
    """
    Calculate weight score (0-60) based on breed standard ranges.
    - In ideal range: 60 points
    - Between min/ideal_min or ideal_max/max: linearly reduced
    - Outside min/max: 0 points
    """
    if current_weight < breed.weight_min_g or current_weight > breed.weight_max_g:
        return 0.0

    if breed.weight_ideal_min_g <= current_weight <= breed.weight_ideal_max_g:
        return 60.0

    if current_weight < breed.weight_ideal_min_g:
        span = breed.weight_ideal_min_g - breed.weight_min_g
        if span <= 0:
            return 0.0
        ratio = (current_weight - breed.weight_min_g) / span
        return 60.0 * ratio

    # above ideal, below max
    span = breed.weight_max_g - breed.weight_ideal_max_g
    if span <= 0:
        return 0.0
    ratio = (breed.weight_max_g - current_weight) / span
    return 60.0 * ratio


def get_weight_position(current_weight: float, breed: BreedStandard) -> WeightRangeInfo:
    """Return weight range info with position and percentage."""
    total_range = breed.weight_max_g - breed.weight_min_g
    if total_range <= 0:
        pct = 50.0
    elif current_weight < breed.weight_min_g:
        pct = 0.0
    elif current_weight > breed.weight_max_g:
        pct = 100.0
    else:
        pct = (current_weight - breed.weight_min_g) / total_range * 100

    if current_weight < breed.weight_min_g:
        position = "below_min"
    elif current_weight < breed.weight_ideal_min_g:
        position = "below_ideal"
    elif current_weight <= breed.weight_ideal_max_g:
        position = "in_ideal"
    elif current_weight <= breed.weight_max_g:
        position = "above_ideal"
    else:
        position = "above_max"

    return WeightRangeInfo(
        min_g=breed.weight_min_g,
        ideal_min_g=breed.weight_ideal_min_g,
        ideal_max_g=breed.weight_ideal_max_g,
        max_g=breed.weight_max_g,
        current_position=position,
        current_percentage=round(pct, 1),
    )
