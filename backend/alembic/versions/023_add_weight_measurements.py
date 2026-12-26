"""Add weight measurements and copy existing daily weights into it

Revision ID: 023
Revises: 022
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '023'
down_revision: Union[str, None] = '022'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'weight_measurements',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('pet_id', UUID(as_uuid=True), sa.ForeignKey('pets.id', ondelete='CASCADE'), nullable=False),
        sa.Column('recorded_date', sa.Date(), nullable=False),
        sa.Column('measured_time', sa.Time(), nullable=True),
        sa.Column('weight', sa.Float(), nullable=False),
        sa.Column('memo', sa.String(500), nullable=True),
        sa.Column('source', sa.String(10), nullable=False),
        sa.Column('excluded_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('entered_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('utc_offset_minutes', sa.Integer(), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("source IN ('manual', 'shelter')", name='ck_weight_measurements_source'),
    )
    op.create_index('ix_weight_measurements_pet_date', 'weight_measurements', ['pet_id', 'recorded_date'])
    # 측정 시각은 저장된 적이 없으므로 비워 둔다(시각 모름).
    op.execute("""
        INSERT INTO weight_measurements (id, pet_id, recorded_date, weight, memo, source, created_at)
        SELECT id, pet_id, recorded_date, weight, memo, 'manual', created_at FROM weight_records
    """)


def downgrade() -> None:
    op.drop_table('weight_measurements')
