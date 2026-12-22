"""Add hospital_reports

Revision ID: 031
Revises: 030
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '031'
down_revision: Union[str, None] = '030'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'hospital_reports',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('hospital_id', UUID(as_uuid=True), sa.ForeignKey('hospitals.id', ondelete='CASCADE'), nullable=False),
        sa.Column('user_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('kind', sa.String(20), nullable=False),
        sa.Column('detail', sa.Text(), nullable=True),
        sa.Column('reported_at', sa.DateTime(timezone=True), nullable=False),
        sa.Column('resolved_at', sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index('uq_hospital_reports_open', 'hospital_reports', ['user_id', 'hospital_id', 'kind'],
                    unique=True, postgresql_where=sa.text('resolved_at IS NULL'))
    op.create_index('ix_hospital_reports_user_reported', 'hospital_reports', ['user_id', 'reported_at'])


def downgrade() -> None:
    op.drop_table('hospital_reports')
