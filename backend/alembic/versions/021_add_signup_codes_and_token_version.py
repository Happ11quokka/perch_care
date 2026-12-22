"""Add signup_codes, users.email_verified_at, users.token_version

Revision ID: 021
Revises: 020
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '021'
down_revision: Union[str, None] = '020'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # 기존 계정은 확인 여부를 알 수 없어 NULL로 둔다. 기존 토큰은 버전 0으로 계속 쓸 수 있다.
    op.add_column('users', sa.Column('email_verified_at', sa.DateTime(timezone=True), nullable=True))
    op.add_column('users', sa.Column('token_version', sa.Integer(), nullable=False, server_default='0'))
    op.create_table(
        'signup_codes',
        sa.Column('email', sa.String(255), primary_key=True),
        sa.Column('code', sa.String(6), nullable=False),
        sa.Column('expires_at', sa.DateTime(timezone=True), nullable=False),
        sa.Column('attempts', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
    )


def downgrade() -> None:
    op.drop_table('signup_codes')
    op.drop_column('users', 'token_version')
    op.drop_column('users', 'email_verified_at')
