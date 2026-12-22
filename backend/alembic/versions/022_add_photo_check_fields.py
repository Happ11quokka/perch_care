"""Add photo identity to ai_vision_logs and ai_health_checks

Revision ID: 022
Revises: 020
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '022'
down_revision: Union[str, None] = '020'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column('ai_vision_logs', sa.Column('image_sha256', sa.String(64), nullable=True))
    op.add_column('ai_vision_logs', sa.Column('in_flight', sa.Integer(), nullable=False, server_default='0'))
    op.create_index('uq_ai_vision_logs_photo', 'ai_vision_logs', ['user_id', 'image_sha256'], unique=True)
    op.add_column('ai_health_checks', sa.Column('vision_log_id', UUID(as_uuid=True), nullable=True))
    op.create_foreign_key('fk_ai_health_checks_vision_log', 'ai_health_checks', 'ai_vision_logs',
                          ['vision_log_id'], ['id'], ondelete='SET NULL')
    op.create_index('uq_ai_health_checks_photo', 'ai_health_checks', ['vision_log_id', 'pet_id'], unique=True)


def downgrade() -> None:
    op.drop_index('uq_ai_health_checks_photo', table_name='ai_health_checks')
    op.drop_constraint('fk_ai_health_checks_vision_log', 'ai_health_checks', type_='foreignkey')
    op.drop_column('ai_health_checks', 'vision_log_id')
    op.drop_index('uq_ai_vision_logs_photo', table_name='ai_vision_logs')
    op.drop_column('ai_vision_logs', 'in_flight')
    op.drop_column('ai_vision_logs', 'image_sha256')
