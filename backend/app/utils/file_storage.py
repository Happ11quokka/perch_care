import os
import shutil
import uuid
from pathlib import Path
import aiofiles
from starlette.staticfiles import StaticFiles
from app.config import get_settings

settings = get_settings()


async def save_image_bytes(
    image_bytes: bytes,
    user_id: str,
    ext: str = ".jpg",
    sub_dir: str = "health-check-images",
) -> str:
    """이미지를 디스크에 저장한다. 앱이 보낸 bytes는 photo.to_clean_jpeg를 거쳐서 넘긴다."""
    dir_path = os.path.join(settings.upload_dir, sub_dir, user_id)
    os.makedirs(dir_path, exist_ok=True)

    filename = f"{uuid.uuid4()}{ext}"
    file_path = os.path.join(dir_path, filename)

    try:
        async with aiofiles.open(file_path, "wb") as f:
            await f.write(image_bytes)
    except BaseException:  # 쓰다가 실패하면 반쪽 파일을 남기지 않는다
        if os.path.exists(file_path):
            os.remove(file_path)
        raise

    return f"/uploads/{sub_dir}/{user_id}/{filename}"


def delete_upload_file(file_url: str, user_id: str, sub_dir: str = "health-check-images") -> bool:
    """업로드 파일을 URL 경로로 삭제한다.

    file_url은 앱이 보낸 값일 수 있어 user_id의 폴더 바로 아래 파일만 지운다.

    Returns True if deleted, False if URL invalid or file missing.
    Raises on I/O errors (permission, etc.) so caller can decide retry.
    """
    folder, _, filename = file_url.rpartition("/")
    if folder != f"/uploads/{sub_dir}/{user_id}":
        return False
    file_path = os.path.join(settings.upload_dir, sub_dir, user_id, filename)
    if not os.path.isfile(file_path):
        return False
    os.remove(file_path)
    return True


def user_file_owners() -> set[uuid.UUID]:
    """올린 파일이 있는 사용자."""
    owners = set()
    for folder in Path(settings.upload_dir).glob("*/*"):
        try:
            owners.add(uuid.UUID(folder.name))
        except ValueError:
            continue
    return owners


def delete_user_files(user_id: str) -> None:
    """사용자가 올린 파일을 종류에 상관없이 모두 지운다. 파일은 늘 `{sub_dir}/{user_id}/`에 저장한다."""
    for folder in Path(settings.upload_dir).glob(f"*/{user_id}"):
        shutil.rmtree(folder)


_IMAGE_TYPES = {
    ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".png": "image/png", ".gif": "image/gif",
    ".webp": "image/webp", ".heic": "image/heic", ".heif": "image/heif",
}


class UploadedImages(StaticFiles):
    """올라온 파일을 이미지로만 보여 준다. 이미지가 아닌 파일은 브라우저가 열지 않고 내려받는다."""

    async def get_response(self, path, scope):
        response = await super().get_response(path, scope)
        media_type = _IMAGE_TYPES.get(os.path.splitext(path)[1].lower())
        response.headers["Content-Type"] = media_type or "application/octet-stream"
        if not media_type:
            response.headers["Content-Disposition"] = "attachment"
        response.headers["X-Content-Type-Options"] = "nosniff"
        response.headers["Content-Security-Policy"] = "default-src 'none'; sandbox"
        return response
