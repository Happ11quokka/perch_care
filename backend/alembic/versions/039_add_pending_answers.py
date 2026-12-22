"""Add pending_answers for answers that finish after the app is gone

Revision ID: 039
Revises: 038
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '039'
down_revision: Union[str, None] = '038'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'pending_answers',
        sa.Column('question_id', UUID(as_uuid=True), sa.ForeignKey('ai_chat_messages.id', ondelete='CASCADE'),
                  primary_key=True),
        sa.Column('language', sa.String(5), nullable=False),
        sa.Column('attempt', sa.SmallInteger(), nullable=False),
        sa.Column('taken_at', sa.DateTime(timezone=True), nullable=False),
        sa.Column('answered_at', sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index('ix_pending_answers_answering', 'pending_answers', ['taken_at'],
                    postgresql_where=sa.text('answered_at IS NULL'))
    op.create_index('ix_pending_answers_unseen', 'pending_answers', ['answered_at'],
                    postgresql_where=sa.text('answered_at IS NOT NULL'))


def downgrade() -> None:
    op.drop_table('pending_answers')
