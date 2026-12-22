"""Add registered foods and meals

Revision ID: 028
Revises: 027
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import JSONB, UUID

revision: str = '028'
down_revision: Union[str, None] = '027'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'registered_foods',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('user_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('name', sa.String(200), nullable=False),
        sa.Column('kind', sa.String(10), nullable=False),
        sa.Column('nutrients', JSONB(), nullable=False),
        sa.Column('deleted_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("kind IN ('pellet', 'seed', 'formula', 'treat')", name='ck_registered_foods_kind'),
    )
    op.create_index('ix_registered_foods_user_id', 'registered_foods', ['user_id'])

    # 기존 하루치 기록(food_records)은 그대로 두고, 새 앱의 끼니만 여기에 쌓는다.
    op.create_table(
        'food_meals',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('pet_id', UUID(as_uuid=True), sa.ForeignKey('pets.id', ondelete='CASCADE'), nullable=False),
        sa.Column('recorded_date', sa.Date(), nullable=False),
        sa.Column('recorded_time', sa.Time(), nullable=True),
        sa.Column('food_id', UUID(as_uuid=True), nullable=True),
        sa.Column('food_name', sa.String(200), nullable=False),
        sa.Column('grams', sa.Float(), nullable=False),
        sa.Column('memo', sa.String(500), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index('ix_food_meals_pet_date', 'food_meals', ['pet_id', 'recorded_date'])


def downgrade() -> None:
    op.drop_table('food_meals')
    op.drop_table('registered_foods')
