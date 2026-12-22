"""Mark conversations of the released app and keep the names of their birds

Revision ID: 041
Revises: 040
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '041'
down_revision: Union[str, None] = '040'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # 배포하는 동안 앞 버전의 서버가 만드는 대화도 출시된 앱의 것이라 기본값은 true다.
    op.add_column('ai_chat_sessions', sa.Column('from_released_app', sa.Boolean(), nullable=False,
                                                server_default=sa.true()))
    op.execute("""
        UPDATE ai_chat_sessions s SET from_released_app = false
        WHERE EXISTS (SELECT 1 FROM ai_chat_session_birds b WHERE b.session_id = s.id)
           OR EXISTS (SELECT 1 FROM ai_chat_messages m WHERE m.session_id = s.id AND m.reply_to_id IS NOT NULL)
    """)
    # 새를 지운 뒤에도 이름을 보여 준다. 전에는 대화를 만들 때 새의 주인을 확인하지 않았으므로 여기서 본다.
    op.execute("""
        INSERT INTO ai_chat_session_birds (session_id, position, pet_id, name)
        SELECT s.id, 0, p.id, p.name
        FROM ai_chat_sessions s JOIN pets p ON p.id = s.pet_id AND p.user_id = s.user_id
        WHERE s.from_released_app
    """)


def downgrade() -> None:
    op.execute("""
        DELETE FROM ai_chat_session_birds b USING ai_chat_sessions s
        WHERE s.id = b.session_id AND s.from_released_app
    """)
    op.drop_column('ai_chat_sessions', 'from_released_app')
