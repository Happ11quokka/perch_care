"""올라온 사진 읽기: 크기를 넘으면 받다가 멈추고, 실제로 열리는 사진만 통과시킨다."""
import asyncio
from io import BytesIO

from fastapi import HTTPException, Request, status
from PIL import Image, ImageOps
from starlette.datastructures import FormData, UploadFile
from starlette.formparsers import MultiPartException, MultiPartParser

_FORM_OVERHEAD = 16 * 1024       # 사진 말고 다른 항목과 구분자가 쓰는 크기
_MAX_PIXELS = 50_000_000         # 작은 파일이 거대한 그림으로 풀리는 것을 막는다
_MAX_SIDE = 2048


async def read_photo_form(request: Request, max_bytes: int, field: str = "image") -> tuple[bytes, FormData]:
    """멀티파트 본문을 읽는다. 라우트에서 File/Form 대신 쓴다."""
    too_large = HTTPException(status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, "사진이 너무 커요")

    async def capped():
        received = 0
        async for chunk in request.stream():
            received += len(chunk)
            if received > max_bytes + _FORM_OVERHEAD:
                raise too_large
            yield chunk

    if not request.headers.get("content-type", "").startswith("multipart/form-data"):
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "사진을 보내 주세요")
    try:
        form = await MultiPartParser(request.headers, capped(), max_files=1, max_fields=4).parse()
    except MultiPartException:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "요청을 읽을 수 없어요")
    try:
        upload = form.get(field)
        if not isinstance(upload, UploadFile):
            raise HTTPException(status.HTTP_400_BAD_REQUEST, "사진을 보내 주세요")
        data = await upload.read()
    finally:
        await form.close()
    if len(data) > max_bytes:
        raise too_large
    return data, form


async def to_clean_jpeg(data: bytes) -> bytes:
    """사진을 실제로 열어 새 JPEG로 만든다. 촬영 위치 같은 부가 정보는 남지 않는다."""
    try:
        return await asyncio.to_thread(_convert, data)
    except Exception:  # Pillow는 깨진 파일마다 다른 예외를 낸다
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "열 수 없는 사진이에요")


def _convert(data: bytes) -> bytes:
    with Image.open(BytesIO(data), formats=("JPEG", "PNG", "WEBP")) as image:
        if image.width * image.height > _MAX_PIXELS:
            raise ValueError("too many pixels")
        image.load()
        photo = ImageOps.exif_transpose(image).convert("RGBA")
    photo.thumbnail((_MAX_SIDE, _MAX_SIDE))
    flat = Image.new("RGB", photo.size, "white")
    flat.paste(photo, mask=photo.getchannel("A"))
    out = BytesIO()
    flat.save(out, "JPEG", quality=88)
    return out.getvalue()
