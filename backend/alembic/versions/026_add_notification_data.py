"""Add tap destination data and actor to notifications

Revision ID: 026
Revises: 025
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import JSONB, UUID

revision: str = '026'
down_revision: Union[str, None] = '025'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column('notifications', sa.Column('data', JSONB(), nullable=True))
    op.add_column('notifications', sa.Column(
        'actor_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=True,
    ))
    op.create_index('ix_notifications_actor_id', 'notifications', ['actor_id'])


def downgrade() -> None:
    op.drop_index('ix_notifications_actor_id', table_name='notifications')
    op.drop_column('notifications', 'actor_id')
    op.drop_column('notifications', 'data')
