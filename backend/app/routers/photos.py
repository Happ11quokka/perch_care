from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Request

from app.config import get_settings
from app.dependencies import get_current_user_id
from app.utils.file_storage import UploadedImages

router = APIRouter(prefix="/photos", tags=["photos"])

_files = UploadedImages(directory=get_settings().upload_dir, check_dir=False)


@router.get("/{kind}/{owner_id}/{filename}")
async def get_photo(
    kind: str, owner_id: UUID, filename: str, request: Request, user_id: UUID = Depends(get_current_user_id),
):
    """올린 사람에게만 사진을 보여 준다. 새 앱은 응답의 image_url에서 /uploads를 이 주소로 바꿔 연다."""
    if owner_id != user_id:
        raise HTTPException(status_code=404, detail="Photo not found")
    response = await _files.get_response(f"{kind}/{user_id}/{filename}", request.scope)
    response.headers["Cache-Control"] = "private, no-cache"
    return response
