"""Add ai_chat_session_birds, reply_to_id and question_id for two-bird conversations

Revision ID: 038
Revises: 037
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '038'
down_revision: Union[str, None] = '037'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # 이미 있는 대화는 한 마리 대화다. 줄을 만들지 않고 pet_id로 읽는다.
    op.create_table(
        'ai_chat_session_birds',
        sa.Column('session_id', UUID(as_uuid=True), sa.ForeignKey('ai_chat_sessions.id', ondelete='CASCADE'),
                  primary_key=True),
        sa.Column('position', sa.SmallInteger(), primary_key=True),
        sa.Column('pet_id', UUID(as_uuid=True), sa.ForeignKey('pets.id', ondelete='SET NULL'), nullable=True),
        sa.Column('name', sa.String(100), nullable=False),
        sa.CheckConstraint('position IN (0, 1)', name='ck_ai_chat_session_birds_two'),
    )
    op.create_index('ix_ai_chat_session_birds_pet_id', 'ai_chat_session_birds', ['pet_id'])
    op.add_column('ai_chat_messages', sa.Column('reply_to_id', UUID(as_uuid=True), nullable=True))
    op.create_foreign_key('fk_ai_chat_messages_reply_to_id', 'ai_chat_messages', 'ai_chat_messages',
                          ['reply_to_id'], ['id'], ondelete='CASCADE')
    op.create_unique_constraint('uq_ai_chat_messages_reply_to_id', 'ai_chat_messages', ['reply_to_id'])
    op.add_column('ai_encyclopedia_logs', sa.Column('question_id', UUID(as_uuid=True), nullable=True))
    op.create_unique_constraint('uq_ai_encyclopedia_logs_question_id', 'ai_encyclopedia_logs', ['question_id'])


def downgrade() -> None:
    op.drop_constraint('uq_ai_encyclopedia_logs_question_id', 'ai_encyclopedia_logs')
    op.drop_column('ai_encyclopedia_logs', 'question_id')
    op.drop_constraint('uq_ai_chat_messages_reply_to_id', 'ai_chat_messages')
    op.drop_constraint('fk_ai_chat_messages_reply_to_id', 'ai_chat_messages')
    op.drop_column('ai_chat_messages', 'reply_to_id')
    op.drop_index('ix_ai_chat_session_birds_pet_id', table_name='ai_chat_session_birds')
    op.drop_table('ai_chat_session_birds')
