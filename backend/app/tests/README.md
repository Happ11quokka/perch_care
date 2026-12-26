# 서버 테스트

## 실행

```bash
backend/test.sh                     # 전체
backend/test.sh app/tests/test_released_app_contract.py -k weight   # 일부
```

`uv`와 Postgres 실행 파일(`initdb`, `pg_ctl`)이 PATH에 있어야 한다. macOS는 `brew install uv postgresql@17`.
환경 변수, `.env`, 실행 중인 DB는 필요 없다. 여러 폴더에서 동시에 실행해도 된다.

- 실행할 때마다 `/tmp/perch-test-*`에 임시 Postgres를 띄우고, 빈 DB에 마이그레이션을 모두 적용한 뒤, 끝나면 지운다.
- 셸과 `.env`의 `DATABASE_URL`, API 키는 무시한다. 임시 Postgres가 아닌 주소가 설정되면 실행을 멈춘다.
- 시간대는 운영 서버와 같은 UTC다.

## 테스트 쓰기

`async` 없이 쓴다. fixture는 `conftest.py`에 있다.

```python
def test_owner_sees_weight(user, pet, new_user):
    url = f"/pets/{pet['id']}/weights/"
    assert user.post(url, json={"recorded_date": "2026-03-10", "weight": 92.5}).status_code == 201
    assert user.get(url).json()[0]["weight"] == 92.5
    assert new_user().get(url).status_code == 404
```

| fixture | 내용 |
|---|---|
| `client` | 로그인하지 않은 앱. 경로에 `/api/v1`은 쓰지 않는다 |
| `user`, `new_user()` | 가입하고 로그인한 앱 |
| `pet`, `new_pet(user, **항목)` | 등록한 새의 응답. `pet`의 주인은 `user`다 |
| `operator` | 운영자 키를 가진 클라이언트. `/admin/...` API용 |
| `fakes` | 아래의 가짜 |
| `send_pushes()` | 요청이 저장해 둔 푸시를 보낸다(운영에서는 스케줄러가 한다). 결과는 `fakes.pushes` |
| `sql("...", 이름=값)` | API로 만들거나 볼 수 없는 데이터만 직접 다룬다 |

테스트마다 DB를 새로 복제하므로 지울 필요가 없다. 마이그레이션이 넣은 기본 데이터는 남아 있다.
호출 제한도 실제로 동작한다. IP별 제한이 겹치지 않게 사용자마다 IP가 다르다.

## 가짜로 바꾼 것

| 대상 | 쓰는 법 |
|---|---|
| OpenAI 답변 | `fakes.ai_reply = "답변"` 또는 예외. 요청마다 다르면 `lambda request: ...`. 보낸 요청은 `fakes.ai_requests` |
| 푸시 | 보낸 내용은 `fakes.pushes`. 만료된 토큰은 `fakes.push_result = (False, True)` |
| 메일 | `fakes.emails[0]["code"]`. 재설정 코드와 가입 확인 코드가 함께 들어온다 |
| 소셜 토큰 | `fakes.social["토큰"] = {"sub": "1", "email": "a@example.com", "email_verified": True}`. 없는 토큰은 검증 실패 |

DeepSeek, 벡터 검색, LangSmith는 설정이 없어서 꺼진다. 나머지는 모두 실제 코드다.

## 출시된 앱의 계약

`test_released_app_contract.py`는 출시된 앱이 보내는 요청 그대로다. 깨지면 테스트가 아니라 서버를 고친다.
