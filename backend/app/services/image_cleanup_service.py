import logging
from collections.abc import Iterable
from datetime import datetime, timezone, timedelta
from uuid import UUID

from fastapi.concurrency import run_in_threadpool
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.ai_health_check import AiHealthCheck
from app.models.pet import Pet
from app.models.user import User

logger = logging.getLogger(__name__)

HEALTH_CHECK_IMAGE_RETENTION_DAYS = 30  # 앱의 photoRetention, birdPhotos_retention과 같다


async def cleanup_expired_health_check_images(db: AsyncSession) -> int:
    """30일 이상 된 건강체크 이미지 파일을 삭제하고 image_url을 NULL로 설정한다.

    ⚠️ Production 배포 시: file_storage.delete_upload_file()을
    외부 오브젝트 스토리지(S3/R2) 삭제로 교체해야 함.
    """
    from app.utils.file_storage import delete_upload_file

    cutoff = datetime.now(timezone.utc) - timedelta(days=HEALTH_CHECK_IMAGE_RETENTION_DAYS)
    result = await db.execute(
        select(AiHealthCheck, Pet.user_id).join(Pet, Pet.id == AiHealthCheck.pet_id).where(
            AiHealthCheck.image_url != None,  # noqa: E711
            AiHealthCheck.checked_at < cutoff,
        )
    )
    checks = result.all()
    if not checks:
        return 0

    deleted = 0
    skipped = 0
    for check, owner_id in checks:
        try:
            file_deleted = delete_upload_file(check.image_url, str(owner_id))
            if not file_deleted:
                logger.debug(
                    f"File not found or invalid URL, clearing image_url: {check.image_url}"
                )
            check.image_url = None
            deleted += 1
        except Exception as e:
            logger.warning(
                f"Failed to delete image file {check.image_url}, "
                f"skipping to retry next run: {e}"
            )
            skipped += 1

    await db.commit()
    logger.info(
        f"Expired health check images cleaned: {deleted} records "
        f"(skipped {skipped} due to errors)"
    )
    return deleted


async def delete_photos(owner_id: UUID, urls: Iterable[str]) -> None:
    """지운 결과의 사진 파일을 지운다. 결과를 지운 것이 확정된 뒤에 부른다.

    파일을 못 지워도 결과는 이미 없으므로 요청을 실패로 만들지 않고 로그만 남긴다.
    """
    from app.utils.file_storage import delete_upload_file

    for url in urls:
        try:
            await run_in_threadpool(delete_upload_file, url, str(owner_id))
        except OSError:
            logger.exception("Could not delete the photo of a deleted health check")


async def delete_files_of_deleted_accounts(db: AsyncSession) -> int:
    """탈퇴한 계정의 파일이 남아 있으면 지운다. 탈퇴 때 지우지 못했거나 그 순간에 저장된 파일이다."""
    from app.utils.file_storage import delete_user_files, user_file_owners

    # 폴더를 먼저 읽는다. 그 뒤에 가입한 사용자의 폴더는 여기에 없다.
    owners = await run_in_threadpool(user_file_owners)
    if not owners:
        return 0
    gone = owners - set(await db.scalars(select(User.id).where(User.id.in_(owners))))
    for user_id in gone:
        try:
            await run_in_threadpool(delete_user_files, str(user_id))
        except OSError:
            logger.exception("Could not delete uploaded files of a deleted account")
    return len(gone)
