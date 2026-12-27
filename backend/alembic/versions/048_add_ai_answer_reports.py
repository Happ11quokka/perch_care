"""Add reports of AI answers

Revision ID: 048
Revises: 047
Create Date: 2026-12-27
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '048'
down_revision: Union[str, None] = '047'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'ai_answer_reports',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('user_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('message_id', UUID(as_uuid=True), sa.ForeignKey('ai_chat_messages.id', ondelete='CASCADE')),
        sa.Column('health_check_id', UUID(as_uuid=True), sa.ForeignKey('ai_health_checks.id', ondelete='CASCADE')),
        sa.Column('kind', sa.String(20), nullable=False),
        sa.Column('detail', sa.Text()),
        sa.Column('reported_at', sa.DateTime(timezone=True), nullable=False),
        sa.Column('resolved_at', sa.DateTime(timezone=True)),
        sa.CheckConstraint('(message_id IS NULL) <> (health_check_id IS NULL)', name='ck_ai_answer_reports_one_target'),
    )
    open_only = sa.text('resolved_at IS NULL')
    op.create_index('uq_ai_answer_reports_open_message', 'ai_answer_reports', ['message_id'], unique=True,
                    postgresql_where=open_only)
    op.create_index('uq_ai_answer_reports_open_check', 'ai_answer_reports', ['health_check_id'], unique=True,
                    postgresql_where=open_only)
    op.create_index('ix_ai_answer_reports_user_reported', 'ai_answer_reports', ['user_id', 'reported_at'])


def downgrade() -> None:
    op.drop_table('ai_answer_reports')
