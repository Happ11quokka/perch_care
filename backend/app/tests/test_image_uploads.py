"""사진을 받는 두 경로(analyze, upload-image)와 올라온 파일을 보여 주는 /uploads."""
import asyncio
import base64
import json
from concurrent.futures import ThreadPoolExecutor
from io import BytesIO
from pathlib import Path

import aiofiles.threadpool.binary
import pytest
from PIL import Image

from app.config import get_settings
from app.main import app

ROUTES = ["analyze", "upload-image"]
CHUNK = 64 * 1024
HTML = b"<script>alert(1)</script>"
OBSERVED = {"visible": True, "signs": [], "needs_vet_now": False}  # AI의 답


def picture(fmt="JPEG", size=(64, 48), color="green", mode="RGB", **save) -> bytes:
    out = BytesIO()
    Image.new(mode, size, color).save(out, fmt, **save)
    return out.getvalue()


def stored() -> set[Path]:
    return {p for p in Path(get_settings().upload_dir).rglob("*") if p.is_file()}


def used(api):
    return api.get("/ai/quota").json()["vision"]["monthly_used"]


@pytest.fixture(autouse=True)
def reply(fakes):
    fakes.ai_reply = json.dumps(OBSERVED)


@pytest.fixture
def send(user, pet):
    """출시된 앱처럼 보낸다."""
    def run(route, data, name="photo.jpg", type_="image/jpeg", api=user):
        url = f"/pets/{pet['id']}/health-checks/{route}"
        if route == "upload-image":
            return api.post(url, files={"file": (name, data, type_)})
        return api.post(url, data={"mode": "full_body", "language": "ko"}, files={"image": (name, data, type_)})
    return run


def show(client, response):
    """앱이 받은 주소로 사진을 연다."""
    assert response.status_code in (200, 201), response.text
    return client.get("http://testserver" + response.json()["image_url"])


# ── 출시된 앱이 보내는 사진 ─────────────────────────────────────────────

def test_analyze_keeps_the_released_response(send, client, fakes, user, pet):
    r = send("analyze", picture())
    assert r.status_code == 201
    body = r.json()
    assert set(body) == {"id", "pet_id", "check_type", "image_url", "result", "confidence_score", "status",
                         "checked_at", "created_at"}
    assert (body["check_type"], body["status"]) == ("full_body", "not_visible")
    assert body["result"].keys() >= {"findings", "overall_status", "confidence_score", "recommendations"}
    assert show(client, r).headers["content-type"] == "image/jpeg"
    assert used(user) == 1


# 안드로이드는 줄인 사진에 원래 이름을 붙인다. 투명한 곳이 있으면 이름과 달리 PNG가 온다.
@pytest.mark.parametrize("route", ROUTES)
@pytest.mark.parametrize("data, name, type_", [
    (picture(), "scaled_1.jpg", "image/jpeg"),
    (picture("PNG"), "a.png", "image/png"),
    (picture("PNG", mode="RGBA", color=(0, 128, 0, 0)), "scaled_1.jpg", "image/jpeg"),
    (picture("PNG", mode="P", color=1), "a.png", "image/png"),
    (picture("PNG", mode="L", color=90), "a.png", "image/png"),
    (picture("WEBP"), "a.webp", "image/webp"),
    (picture("JPEG", mode="CMYK", color=(0, 9, 9, 9)), "a.jpg", "image/jpeg"),
    (picture("MPO", save_all=True, append_images=[Image.new("RGB", (8, 8))]), "a.jpg", "image/jpeg"),
    (picture(), "scaled_1.bmp", "application/octet-stream"),
    (picture(size=(1920, 9000)), "long.jpg", "image/jpeg"),
], ids=["jpeg", "png", "투명한 PNG인데 jpg", "색상표 PNG", "흑백 PNG", "webp", "CMYK", "MPO", "이름이 bmp", "긴 화면"])
def test_real_photos_are_stored_as_jpeg(send, client, fakes, route, data, name, type_):
    r = send(route, data, name, type_)
    page = show(client, r)
    assert r.json()["image_url"].endswith(".jpg")
    assert page.headers["content-type"] == "image/jpeg"
    assert Image.open(BytesIO(page.content)).format == "JPEG"
    if route == "analyze":  # AI도 저장한 것과 같은 사진을 받는다
        assert _sent_to_ai(fakes) == page.content


def _sent_to_ai(fakes) -> bytes:
    for message in fakes.ai_requests[-1]["messages"]:
        for part in message["content"] if isinstance(message["content"], list) else []:
            if part["type"] == "image_url":
                prefix, _, data = part["image_url"]["url"].partition(",")
                assert prefix == "data:image/jpeg;base64"
                return base64.b64decode(data)
    raise AssertionError("사진을 보내지 않았다")


@pytest.mark.parametrize("route", ROUTES)
def test_location_is_dropped_and_orientation_is_kept(send, client, route):
    image = Image.new("RGB", (80, 40), "blue")
    image.paste("red", (0, 0, 40, 40))  # 왼쪽이 빨강
    exif = Image.Exif()
    exif[0x0112] = 6  # 오른쪽으로 90도 돌려서 봐야 바른 사진
    exif.get_ifd(0x8825)[1] = "N"
    out = BytesIO()
    image.save(out, "JPEG", exif=exif, icc_profile=b"color profile")
    seen = Image.open(BytesIO(show(client, send(route, out.getvalue())).content))
    assert dict(seen.getexif()) == {}
    assert seen.size == (40, 80)
    assert seen.getpixel((20, 10))[0] > 200 and seen.getpixel((20, 70))[2] > 200  # 위가 빨강, 아래가 파랑
    assert seen.info["icc_profile"] == b"color profile"  # 색은 그대로


# ── 사진이 아닌 것 ─────────────────────────────────────────────────────

@pytest.mark.parametrize("route", ROUTES)
@pytest.mark.parametrize("data", [
    HTML, b"", b"\xff\xd8\xff" + HTML, picture()[:300], picture("GIF"),
    b'<svg xmlns="http://www.w3.org/2000/svg"/>', b"\0\0\0\x18ftypheic" + b"\0" * 200,
    picture("PNG", size=(9000, 9000)),
], ids=["html", "빈 파일", "jpeg인 척", "잘린 사진", "gif", "svg", "heic", "너무 큰 그림"])
def test_other_files_are_refused(send, fakes, user, route, data):
    before = stored()
    assert send(route, data).status_code == 400
    assert (stored(), used(user), fakes.ai_requests) == (before, 0, [])


# ── 크기와 권한 ────────────────────────────────────────────────────────

def _send_slowly(api, pet, route, size, while_receiving=None, **headers):
    """조금씩 보내면서 서버가 얼마나 가져갔는지 센다. TestClient는 본문을 한 번에 읽어서 쓸 수 없다."""
    field = "file" if route == "upload-image" else "image"
    head = ('--b\r\nContent-Disposition: form-data; name="mode"\r\n\r\nfull_body\r\n'
            f'--b\r\nContent-Disposition: form-data; name="{field}"; filename="a.jpg"\r\n'
            "Content-Type: image/jpeg\r\n\r\n")
    chunks = [head.encode()]
    chunks += [b"0" * CHUNK] * (size // CHUNK) + [b"\r\n--b--\r\n"]
    taken, status = [], []

    async def receive():
        if len(taken) == 5 and while_receiving:
            while_receiving()
        taken.append(chunks[len(taken)])
        return {"type": "http.request", "body": taken[-1], "more_body": len(taken) < len(chunks)}

    async def respond(message):
        if message["type"] == "http.response.start":
            status.append(message["status"])

    path = f"/api/v1/pets/{pet['id']}/health-checks/{route}"
    sent = {**api.headers, **headers, "content-type": "multipart/form-data; boundary=b"}
    asyncio.run(app({
        "type": "http", "method": "POST", "path": path, "raw_path": path.encode(), "query_string": b"",
        "headers": [(k.lower().encode(), v.encode()) for k, v in sent.items()],
        "client": ("10.0.9.9", 1), "server": ("testserver", 80), "scheme": "http", "http_version": "1.1",
    }, receive, respond))
    return status[0], sum(map(len, taken))


@pytest.mark.parametrize("route", ROUTES)
def test_too_large_file_is_413(send, route, monkeypatch):
    monkeypatch.setattr(get_settings(), "max_upload_size", 100_000)
    before = stored()
    assert send(route, picture() + b"0" * 100_000).status_code == 413
    assert send(route, picture() + b"0" * 5_000_000).status_code == 413
    assert send(route, picture()).status_code in (200, 201)
    assert len(stored() - before) == 1


@pytest.mark.parametrize("route", ROUTES)
def test_too_large_file_is_not_received_to_the_end(user, pet, route):
    before = stored()
    # 길이를 알려 주면 받기 전에, 알려 주지 않으면 한도를 넘는 순간 멈춘다.
    assert _send_slowly(user, pet, route, 60_000_000, **{"content-length": "60000300"}) == (413, 0)
    status, taken = _send_slowly(user, pet, route, 60_000_000)
    assert status == 413
    assert taken < 11_000_000
    assert stored() == before


@pytest.mark.parametrize("route", ROUTES)
def test_callers_without_permission_are_refused_before_the_body(user, pet, new_user, client, route):
    for api, headers, expected in [(client, {}, 403), (client, {"authorization": "Bearer old"}, 401),
                                   (new_user(), {}, 404)]:
        assert _send_slowly(api, pet, route, 5_000_000, **headers) == (expected, 0)


@pytest.mark.parametrize("route", ROUTES)
def test_no_db_connection_is_held_while_receiving(user, pet, sql, route):
    busy = []

    def look():
        with ThreadPoolExecutor(1) as thread:
            busy.append(thread.submit(sql, "SELECT count(*) AS n FROM pg_stat_activity "
                                           "WHERE state = 'idle in transaction'").result()[0]["n"])

    _send_slowly(user, pet, route, 1_000_000, look)
    assert busy == [0]


def test_failed_write_leaves_no_partial_file(send, user, monkeypatch):
    before = stored()

    async def disk_full(self, data):
        self._file.write(data[:10])
        raise OSError("No space left on device")

    monkeypatch.setattr(aiofiles.threadpool.binary.AsyncBufferedIOBase, "write", disk_full)
    r = send("analyze", picture())
    assert (r.status_code, r.json()["image_url"]) == (201, None)  # 분석 결과는 그대로 준다
    assert stored() == before


# ── 이미 올라와 있는 파일 ───────────────────────────────────────────────

@pytest.mark.parametrize("name, content, media_type, shown", [
    ("old.jpg", picture(), "image/jpeg", True),
    ("old.JPEG", picture(), "image/jpeg", True),
    ("old.png", picture("PNG"), "image/png", True),
    ("old.webp", picture("WEBP"), "image/webp", True),
    ("old.heic", b"heic", "image/heic", True),
    ("fake.jpg", HTML, "image/jpeg", True),
    ("old.html", HTML, "application/octet-stream", False),
    ("old.svg", b"<svg/>", "application/octet-stream", False),
    ("old.xhtml", HTML, "application/octet-stream", False),
    ("old", picture(), "application/octet-stream", False),
])
def test_stored_files_open_only_as_images(client, name, content, media_type, shown):
    folder = Path(get_settings().upload_dir) / "health-check-images" / "old-user"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / name).write_bytes(content)
    url = f"http://testserver/uploads/health-check-images/old-user/{name}"
    r = client.get(url)
    assert (r.status_code, r.content) == (200, content)  # 앱은 형식 표시를 보지 않고 내용으로 그린다
    again = client.get(url, headers={"If-None-Match": r.headers["etag"]})
    assert again.status_code == 304
    for response in (r, again):
        assert response.headers["content-type"] == media_type
        assert ("attachment" in response.headers.get("content-disposition", "")) is not shown
        assert response.headers["x-content-type-options"] == "nosniff"
        assert "sandbox" in response.headers["content-security-policy"]


# ── 로그인한 주인에게만 여는 주소 (새 앱) ─────────────────────────────────

@pytest.fixture
def photo(send):
    """올린 사진의 새 주소와 출시된 앱이 여는 주소."""
    url = send("upload-image", picture()).json()["image_url"]
    return url.replace("/uploads/", "/photos/", 1), "http://testserver" + url


def test_the_owner_opens_the_photo(user, client, photo):
    new, released = photo
    r = user.get(new)
    assert r.status_code == 200
    assert r.content == client.get(released).content
    assert r.headers["content-type"] == "image/jpeg"
    assert r.headers["cache-control"] == "private, no-cache"
    assert r.headers["x-content-type-options"] == "nosniff"
    assert user.get(new, headers={"If-None-Match": r.headers["etag"]}).status_code == 304


def test_only_the_signed_in_owner_opens_the_photo(user, new_user, client, photo):
    new, _ = photo
    assert client.get(new).status_code == 403
    assert client.get(new, headers={"Authorization": "Bearer old"}).status_code == 401
    other = new_user()
    assert other.get(new).status_code == 404
    me = other.get("/users/me/profile").json()["id"]
    assert user.get(new).status_code == 200
    kind, owner, name = new.split("/")[-3:]
    for path in (f"{kind}/{me}/{name}", f"{kind}/{me}/..%2F{owner}%2F{name}", f"{kind}/{me}/%2E%2E"):
        assert other.get(f"/photos/{path}").status_code == 404


def test_released_apps_still_open_the_photo(client, photo):
    """출시된 앱은 로그인 정보를 보내지 않고 받은 주소를 그대로 연다."""
    assert client.get(photo[1]).status_code == 200
