"""Add notification settings, user timezone/language and push outbox

Revision ID: 021
Revises: 020
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import JSONB, UUID

revision: str = '021'
down_revision: Union[str, None] = '020'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column('users', sa.Column('timezone', sa.String(64), nullable=True))
    op.add_column('users', sa.Column('language', sa.String(5), nullable=True))
    op.create_table(
        'notification_settings',
        sa.Column('user_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), primary_key=True),
        sa.Column('record_reminder', sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column('reminder_time', sa.Time(), nullable=False, server_default='20:00'),
        sa.Column('reminder_changed_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('friend_news', sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column('together_streak', sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column('answer_arrived', sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column('weekly_summary', sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column('marketing', sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column('marketing_changed_at', sa.DateTime(timezone=True), nullable=True),
    )
    op.create_table(
        'push_outbox',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, server_default=sa.text('gen_random_uuid()')),
        sa.Column('user_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('once_key', sa.String(150), nullable=True),
        sa.Column('texts', JSONB(), nullable=False),
        sa.Column('data', JSONB(), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
        sa.Column('taken_at', sa.DateTime(timezone=True), nullable=True),
        sa.UniqueConstraint('user_id', 'once_key', name='uq_push_outbox_once'),
    )
    op.create_index('ix_push_outbox_waiting', 'push_outbox', ['created_at'],
                    postgresql_where=sa.text('taken_at IS NULL'))
    # 배포 직전에 옛 작업(매일 08:00 UTC)이 오늘 알림을 이미 보냈으면 새 작업이 또 보내지 않게 한다.
    op.execute("""
        INSERT INTO push_outbox (user_id, once_key, texts, data, taken_at)
        SELECT DISTINCT user_id, 'record_reminder:' || to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD'),
               '{}'::jsonb, '{}'::jsonb, now()
        FROM notifications
        WHERE type = 'reminder' AND created_at >= date_trunc('day', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC'
    """)


def downgrade() -> None:
    op.drop_table('push_outbox')
    op.drop_table('notification_settings')
    op.drop_column('users', 'language')
    op.drop_column('users', 'timezone')
