"""Keep the streak days of deleted birds, and let people choose what friends see

Revision ID: 043
Revises: 042
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '043'
down_revision: Union[str, None] = '042'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

_SHARING = ('shares_state', 'shares_recorded_today')


def upgrade() -> None:
    op.create_table(
        'kept_streak_days',
        sa.Column('user_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), primary_key=True),
        sa.Column('recorded_date', sa.Date(), primary_key=True),
        sa.Column('entered_at', sa.DateTime(timezone=True), primary_key=True),
        sa.Column('utc_offset_minutes', sa.Integer(), nullable=False),
    )
    for name in _SHARING:
        op.add_column('users', sa.Column(name, sa.Boolean(), nullable=False, server_default=sa.true()))


def downgrade() -> None:
    for name in reversed(_SHARING):
        op.drop_column('users', name)
    op.drop_table('kept_streak_days')
