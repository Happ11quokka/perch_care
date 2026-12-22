"""Add friend_codes, friend_requests, friendships, friend_blocks

Revision ID: 035
Revises: 034
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision: str = '035'
down_revision: Union[str, None] = '034'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def _user(name: str, **options) -> sa.Column:
    return sa.Column(name, UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), **options)


def _time(name: str) -> sa.Column:
    return sa.Column(name, sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()'))


def upgrade() -> None:
    # 기존 사용자의 코드는 미리 만들지 않는다. 새 앱에서 처음 볼 때 생긴다.
    op.create_table(
        'friend_codes',
        _user('user_id', primary_key=True),
        sa.Column('code', sa.String(4), nullable=False, unique=True),
        _time('created_at'),
    )
    op.create_table(
        'friend_requests',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        _user('sender_id', nullable=False),
        _user('receiver_id', nullable=False),
        _time('sent_at'),
        sa.Column('declined_at', sa.DateTime(timezone=True), nullable=True),
        sa.UniqueConstraint('sender_id', 'receiver_id', name='uq_friend_requests_pair'),
        sa.CheckConstraint('sender_id <> receiver_id', name='ck_friend_requests_not_self'),
    )
    op.create_index('ix_friend_requests_receiver_id', 'friend_requests', ['receiver_id'])
    op.create_table(
        'friendships',
        sa.Column('id', UUID(as_uuid=True), primary_key=True),
        _user('user_a_id', nullable=False),
        _user('user_b_id', nullable=False),
        _time('created_at'),
        sa.UniqueConstraint('user_a_id', 'user_b_id', name='uq_friendships_pair'),
        sa.CheckConstraint('user_a_id < user_b_id', name='ck_friendships_ordered'),
    )
    op.create_index('ix_friendships_user_b_id', 'friendships', ['user_b_id'])
    op.create_table(
        'friend_blocks',
        _user('user_id', primary_key=True),
        _user('blocked_id', primary_key=True),
        _time('created_at'),
    )
    op.create_index('ix_friend_blocks_blocked_id', 'friend_blocks', ['blocked_id'])


def downgrade() -> None:
    op.drop_table('friend_blocks')
    op.drop_table('friendships')
    op.drop_table('friend_requests')
    op.drop_table('friend_codes')
