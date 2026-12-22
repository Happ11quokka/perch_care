"""Add together streak to friendships, add friend_nudges

Revision ID: 036
Revises: 035
Create Date: 2026-12-24
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '036'
down_revision: Union[str, None] = '035'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def _user(name: str, **options) -> sa.Column:
    return sa.Column(name, UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), **options)


def upgrade() -> None:
    op.add_column('friendships', sa.Column('together_since', sa.Date(), nullable=True))
    op.add_column('friendships', _user('together_asked_by', nullable=True))
    op.add_column('friendships', sa.Column('together_asked_at', sa.DateTime(timezone=True), nullable=True))
    op.add_column('friendships', sa.Column(
        'together_declined', sa.Boolean(), nullable=False, server_default=sa.text('false')))
    op.create_table(
        'friend_nudges',
        _user('sender_id', primary_key=True),
        _user('receiver_id', primary_key=True),
        sa.Column('kind', sa.String(10), primary_key=True),
        sa.Column('day', sa.Date(), nullable=False),
    )
    op.create_index('ix_friend_nudges_receiver_id', 'friend_nudges', ['receiver_id'])


def downgrade() -> None:
    op.drop_table('friend_nudges')
    for name in ('together_declined', 'together_asked_at', 'together_asked_by', 'together_since'):
        op.drop_column('friendships', name)
