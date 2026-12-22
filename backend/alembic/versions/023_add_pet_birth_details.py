"""Add adoption date and birth precision to pets

Revision ID: 023
Revises: 020
Create Date: 2026-12-23
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '023'
down_revision: Union[str, None] = '020'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # 기존 행은 모두 null로 둔다. null은 "이 구분이 생기기 전에 저장한 생일"이라는 뜻이다.
    op.add_column('pets', sa.Column('adoption_date', sa.Date(), nullable=True))
    op.add_column('pets', sa.Column('birth_precision', sa.String(12), nullable=True))
    op.add_column('pets', sa.Column('birth_date_earliest', sa.Date(), nullable=True))
    op.add_column('pets', sa.Column('birth_date_latest', sa.Date(), nullable=True))
    op.create_check_constraint(
        'ck_pets_birth_precision', 'pets',
        "birth_precision IN ('day', 'month', 'approximate')",
    )


def downgrade() -> None:
    op.drop_constraint('ck_pets_birth_precision', 'pets', type_='check')
    op.drop_column('pets', 'birth_date_latest')
    op.drop_column('pets', 'birth_date_earliest')
    op.drop_column('pets', 'birth_precision')
    op.drop_column('pets', 'adoption_date')
