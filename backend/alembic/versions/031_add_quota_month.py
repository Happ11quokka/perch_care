"""Add the month each AI use counts against

Revision ID: 031
Revises: 030
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '031'
down_revision: Union[str, None] = '030'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

_TABLES = ('ai_encyclopedia_logs', 'ai_vision_logs')


def upgrade() -> None:
    for table in _TABLES:
        # 기본값은 배포가 겹치는 동안 이전 서버가 남기는 줄을 위한 것이다. 지금까지의 규칙(UTC)과 같다.
        op.add_column(table, sa.Column(
            'quota_month', sa.Date(), nullable=False,
            server_default=sa.text("date_trunc('month', now() AT TIME ZONE 'UTC')::date"),
        ))
        op.execute(f"UPDATE {table} SET quota_month = date_trunc('month', created_at AT TIME ZONE 'UTC')::date")


def downgrade() -> None:
    for table in _TABLES:
        op.drop_column(table, 'quota_month')
