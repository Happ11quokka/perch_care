"""Add terms_agreements, first_use_steps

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


def upgrade() -> None:
    # 기존 사용자의 동의는 알 수 없으므로 행을 만들지 않는다.
    op.create_table(
        'terms_agreements',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        sa.Column('user_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('kind', sa.String(20), nullable=False),
        sa.Column('version', sa.String(10), nullable=False),
        sa.Column('agreed', sa.Boolean(), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
    )
    op.create_index('ix_terms_agreements_user_id', 'terms_agreements', ['user_id'])
    op.create_table(
        'first_use_steps',
        sa.Column('user_id', UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), primary_key=True),
        sa.Column('step', sa.String(20), primary_key=True),
        sa.Column('done_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
    )


def downgrade() -> None:
    op.drop_table('first_use_steps')
    op.drop_index('ix_terms_agreements_user_id', table_name='terms_agreements')
    op.drop_table('terms_agreements')
