#!/bin/sh
# 서버 테스트 실행. 운영과 같은 Python 3.12와 requirements.txt로 돌린다.
# 예: ./test.sh            전체
#     ./test.sh app/tests/test_released_app_contract.py -k weight
cd "$(dirname "$0")" || exit 1
[ $# -gt 0 ] || set -- app/tests
exec uv run --quiet --no-project --python 3.12 --with-requirements requirements.txt python -m pytest -q "$@"
