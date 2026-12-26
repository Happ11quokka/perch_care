"""Remember which device a login belongs to

Revision ID: 042
Revises: 041
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '042'
down_revision: Union[str, None] = '041'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column('users', sa.Column('kept_session_id', sa.String(32), nullable=True))
    op.add_column('device_tokens', sa.Column('session_id', sa.String(32), nullable=True))


def downgrade() -> None:
    op.drop_column('device_tokens', 'session_id')
    op.drop_column('users', 'kept_session_id')
