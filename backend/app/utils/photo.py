"""올라온 사진 읽기: 크기를 넘으면 받다가 멈추고, 실제로 열리는 사진만 통과시킨다."""
import asyncio
import threading
from io import BytesIO

from fastapi import HTTPException, Request, status
from PIL import Image, ImageOps
from starlette.datastructures import FormData, UploadFile
from starlette.formparsers import MultiPartException, MultiPartParser
from starlette.requests import ClientDisconnect

_FORM_OVERHEAD = 64 * 1024       # 사진 말고 다른 항목과 구분자가 쓰는 크기
_MAX_PIXELS = 50_000_000         # 작은 파일이 거대한 그림으로 풀리는 것을 막는다
_MAX_SIDE = 2048
_decoding = threading.BoundedSemaphore(2)  # 큰 사진을 한꺼번에 풀면 메모리가 모자란다


async def read_photo_form(request: Request, max_bytes: int, field: str = "image") -> tuple[bytes, FormData]:
    """멀티파트 본문을 읽는다. 라우트에서 File/Form 대신 쓴다."""
    too_large = HTTPException(
        status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, f"이미지 크기가 {max_bytes // (1024 * 1024)}MB를 초과합니다")
    limit = max_bytes + _FORM_OVERHEAD

    async def capped():
        received = 0
        async for chunk in request.stream():
            received += len(chunk)
            if received > limit:
                raise too_large
            yield chunk

    if not request.headers.get("content-type", "").startswith("multipart/form-data"):
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "사진을 보내 주세요")
    length = request.headers.get("content-length", "")
    if length.isdecimal() and int(length) > limit:
        raise too_large
    try:
        form = await MultiPartParser(request.headers, capped(), max_files=1, max_fields=10).parse()
    except (MultiPartException, ClientDisconnect):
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
    with _decoding, Image.open(BytesIO(data), formats=("JPEG", "PNG", "WEBP")) as image:
        if image.width * image.height > _MAX_PIXELS:
            raise ValueError("too many pixels")
        # 아이폰 사진은 색 정보(ICC)를 빼면 색이 바랜다.
        icc = image.info.get("icc_profile") if image.mode in ("RGB", "RGBA") else None
        image.thumbnail((_MAX_SIDE, _MAX_SIDE))
        photo = ImageOps.exif_transpose(image).convert("RGBA")
        flat = Image.new("RGB", photo.size, "white")
        flat.paste(photo, mask=photo.getchannel("A"))
        out = BytesIO()
        flat.save(out, "JPEG", quality=88, icc_profile=icc)
        return out.getvalue()
