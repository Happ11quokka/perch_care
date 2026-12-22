"""Add food label readings

Revision ID: 032
Revises: 031
Create Date: 2026-12-24
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import JSONB, UUID

revision: str = '032'
down_revision: Union[str, None] = '031'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'food_label_readings',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('user_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('day', sa.Date(), nullable=False),
        sa.Column('state', sa.String(10), nullable=False),
        sa.Column('photo_sha256', sa.String(64), nullable=False),
        sa.Column('nutrients', JSONB(), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("state IN ('reading', 'read', 'failed')", name='ck_food_label_readings_state'),
    )
    op.create_index('ix_food_label_readings_user_id', 'food_label_readings', ['user_id'])


def downgrade() -> None:
    op.drop_table('food_label_readings')
