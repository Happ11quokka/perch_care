"""Add photo_check_id and about_date to ai_chat_messages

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
    # 외래 키를 두지 않는다. 결과를 지운 뒤에도 사진을 붙였던 질문임을 알아야 한다.
    op.add_column('ai_chat_messages', sa.Column('photo_check_id', UUID(as_uuid=True), nullable=True))
    op.add_column('ai_chat_messages', sa.Column('about_date', sa.Date(), nullable=True))
    op.create_index('ix_ai_chat_messages_photo_check_id', 'ai_chat_messages', ['photo_check_id'])


def downgrade() -> None:
    op.drop_index('ix_ai_chat_messages_photo_check_id', table_name='ai_chat_messages')
    op.drop_column('ai_chat_messages', 'about_date')
    op.drop_column('ai_chat_messages', 'photo_check_id')
