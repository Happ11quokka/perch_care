"""Add Lopi shelter devices, their birds and readings

Revision ID: 029
Revises: 028
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '029'
down_revision: Union[str, None] = '028'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'shelters',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('serial', sa.String(32), nullable=False, unique=True),
        sa.Column('device_key', sa.LargeBinary(), nullable=False),
        sa.Column('is_virtual', sa.Boolean(), nullable=False, server_default=sa.text('false')),
        sa.Column('owner_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='SET NULL'), nullable=True),
        sa.Column('claim_id', UUID(as_uuid=True), nullable=True),
        sa.Column('claimed_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('token_hash', sa.String(64), nullable=True, unique=True),
        sa.Column('timezone', sa.String(64), nullable=True),
        sa.Column('blocked_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('last_seen_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('battery_percent', sa.Integer(), nullable=True),
        sa.Column('firmware', sa.String(32), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index('ix_shelters_owner_id', 'shelters', ['owner_id'])

    op.create_table(
        'shelter_birds',
        sa.Column('shelter_id', UUID(as_uuid=True), sa.ForeignKey('shelters.id', ondelete='CASCADE'), primary_key=True),
        sa.Column('pet_id', UUID(as_uuid=True), sa.ForeignKey('pets.id', ondelete='CASCADE'), primary_key=True),
    )
    op.create_index('ix_shelter_birds_pet_id', 'shelter_birds', ['pet_id'])

    op.create_table(
        'shelter_readings',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('shelter_id', UUID(as_uuid=True), sa.ForeignKey('shelters.id', ondelete='CASCADE'), nullable=False),
        sa.Column('user_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('pet_id', UUID(as_uuid=True), sa.ForeignKey('pets.id', ondelete='CASCADE'), nullable=True),
        sa.Column('weight', sa.Float(), nullable=False),
        sa.Column('measured_at', sa.DateTime(timezone=True), nullable=False),
        sa.Column('recorded_date', sa.Date(), nullable=False),
        sa.Column('measured_time', sa.Time(), nullable=False),
        sa.Column('utc_offset_minutes', sa.Integer(), nullable=False),
        sa.Column('received_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index('ix_shelter_readings_shelter_id', 'shelter_readings', ['shelter_id'])
    op.create_index('ix_shelter_readings_pet_id', 'shelter_readings', ['pet_id'])
    op.create_index(
        'ix_shelter_readings_unassigned', 'shelter_readings', ['user_id'],
        postgresql_where=sa.text('pet_id IS NULL'),
    )


def downgrade() -> None:
    op.drop_table('shelter_readings')
    op.drop_table('shelter_birds')
    op.drop_table('shelters')
