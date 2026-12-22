"""Add decisions on undecided shelter readings and shelter alert state

Revision ID: 032
Revises: 031
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '032'
down_revision: Union[str, None] = '031'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column('shelter_readings', sa.Column('dismissed_at', sa.DateTime(timezone=True), nullable=True))
    op.add_column('shelters', sa.Column(
        'alerts_enabled', sa.Boolean(), nullable=False, server_default=sa.text('true')))
    op.add_column('shelters', sa.Column('low_battery_notified_at', sa.DateTime(timezone=True), nullable=True))
    op.add_column('shelters', sa.Column('question_notified_at', sa.DateTime(timezone=True), nullable=True))


def downgrade() -> None:
    op.drop_column('shelters', 'question_notified_at')
    op.drop_column('shelters', 'low_battery_notified_at')
    op.drop_column('shelters', 'alerts_enabled')
    op.drop_column('shelter_readings', 'dismissed_at')
