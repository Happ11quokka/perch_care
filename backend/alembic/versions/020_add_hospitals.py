"""Add hospitals, hospital_changes, holiday_overrides

Revision ID: 020
Revises: 019
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import JSONB, UUID

revision: str = '020'
down_revision: Union[str, None] = '019'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'hospitals',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, server_default=sa.text('gen_random_uuid()')),
        sa.Column('source_id', sa.String(50), nullable=True, unique=True),
        sa.Column('name', sa.String(200), nullable=False),
        sa.Column('region', sa.String(20), nullable=True),
        sa.Column('address', sa.String(300), nullable=True),
        sa.Column('latitude', sa.Float(), nullable=True),
        sa.Column('longitude', sa.Float(), nullable=True),
        sa.Column('coordinate_source', sa.String(50), nullable=True),
        sa.Column('phone', sa.String(30), nullable=True),
        sa.Column('hours', JSONB(), nullable=True),
        sa.Column('bird_hours', JSONB(), nullable=True),
        sa.Column('hours_text', sa.Text(), nullable=True),
        sa.Column('open_24h', sa.Boolean(), nullable=True),
        sa.Column('listed_after_hours', sa.Boolean(), nullable=False, server_default=sa.text('false')),
        sa.Column('night_bird_care', sa.String(10), nullable=False, server_default='unknown'),
        sa.Column('night_bird_care_verified_on', sa.Date(), nullable=True),
        sa.Column('night_bird_care_note', sa.Text(), nullable=True),
        sa.Column('verification_status', sa.String(10), nullable=False, server_default='pending'),
        sa.Column('verified_on', sa.Date(), nullable=True),
        sa.Column('evidence_level', sa.String(20), nullable=True),
        sa.Column('evidence', sa.Text(), nullable=True),
        sa.Column('source', sa.String(30), nullable=False),
        sa.Column('source_url', sa.String(500), nullable=True),
        sa.Column('source_checked_on', sa.Date(), nullable=True),
        sa.Column('note', sa.Text(), nullable=True),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default=sa.text('true')),
        sa.Column('operator_fields', JSONB(), nullable=False, server_default=sa.text("'[]'::jsonb")),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
        sa.CheckConstraint('(latitude IS NULL) = (longitude IS NULL)', name='ck_hospitals_coordinates'),
        sa.CheckConstraint("verification_status = 'pending' OR verified_on IS NOT NULL", name='ck_hospitals_verified'),
        sa.CheckConstraint(
            "night_bird_care <> 'yes' OR (night_bird_care_verified_on IS NOT NULL AND verification_status = 'confirmed')",
            name='ck_hospitals_night_bird_care',
        ),
    )
    op.create_table(
        'hospital_changes',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, server_default=sa.text('gen_random_uuid()')),
        sa.Column('hospital_id', UUID(as_uuid=True), sa.ForeignKey('hospitals.id', ondelete='CASCADE'), nullable=False),
        sa.Column('action', sa.String(10), nullable=False),
        sa.Column('actor', sa.String(10), nullable=False),
        sa.Column('changes', JSONB(), nullable=False),
        sa.Column('changed_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
    )
    op.create_index('ix_hospital_changes_hospital_changed', 'hospital_changes', ['hospital_id', 'changed_at'])
    op.create_table(
        'holiday_overrides',
        sa.Column('day', sa.Date(), primary_key=True),
        sa.Column('name', sa.String(100), nullable=False),
        sa.Column('is_holiday', sa.Boolean(), nullable=False, server_default=sa.text('true')),
    )


def downgrade() -> None:
    op.drop_table('holiday_overrides')
    op.drop_index('ix_hospital_changes_hospital_changed', table_name='hospital_changes')
    op.drop_table('hospital_changes')
    op.drop_table('hospitals')
