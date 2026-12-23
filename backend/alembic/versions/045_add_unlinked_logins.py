"""Remember social logins removed by automatic linking

Revision ID: 045
Revises: 044
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision: str = '045'
down_revision: Union[str, None] = '044'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'unlinked_logins',
        sa.Column('provider', sa.String(50), primary_key=True),
        sa.Column('provider_id', sa.String(255), primary_key=True),
        sa.Column('user_id', postgresql.UUID(as_uuid=True),
                  sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index('ix_unlinked_logins_user_id', 'unlinked_logins', ['user_id'])


def downgrade() -> None:
    op.drop_table('unlinked_logins')
