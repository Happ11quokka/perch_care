"""Track edits and deletions of weight measurements, meals and daily notes

Revision ID: 030
Revises: 029
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '030'
down_revision: Union[str, None] = '029'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

_EDIT_TIMES = [
    ('weight_measurements', 'edited_at'),
    ('food_meals', 'edited_at'),
    ('daily_records', 'mood_edited_at'),
    ('daily_records', 'notes_edited_at'),
]


def upgrade() -> None:
    for table, column in _EDIT_TIMES:
        op.add_column(table, sa.Column(column, sa.DateTime(timezone=True), nullable=True))
    op.create_table(
        'deleted_records',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('pet_id', UUID(as_uuid=True), sa.ForeignKey('pets.id', ondelete='CASCADE'), primary_key=True),
        sa.Column('recorded_date', sa.Date(), nullable=True),
        sa.Column('entry_key', UUID(as_uuid=True), nullable=True),
        sa.Column('deleted_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index('ix_deleted_records_pet_date', 'deleted_records', ['pet_id', 'recorded_date'])


def downgrade() -> None:
    op.drop_table('deleted_records')
    for table, column in _EDIT_TIMES:
        op.drop_column(table, column)
