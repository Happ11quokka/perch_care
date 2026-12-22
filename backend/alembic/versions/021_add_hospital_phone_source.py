"""Add phone source and date to hospitals

Revision ID: 021
Revises: 020
Create Date: 2026-12-24
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '021'
down_revision: Union[str, None] = '020'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column('hospitals', sa.Column('phone_source', sa.String(30), nullable=True))
    op.add_column('hospitals', sa.Column('phone_as_of', sa.Date(), nullable=True))
    # 이미 있는 번호는 병원 공식 채널에서 옮긴 것이거나 운영자가 적은 것이다.
    op.execute("""
        UPDATE hospitals SET
            phone_source = CASE WHEN operator_fields ? 'phone' OR source = 'operator' THEN 'operator' ELSE 'official_channel' END,
            phone_as_of = CASE WHEN operator_fields ? 'phone' OR source = 'operator'
                               THEN (updated_at AT TIME ZONE 'Asia/Seoul')::date ELSE source_checked_on END
        WHERE phone IS NOT NULL
    """)
    op.create_check_constraint('ck_hospitals_phone_source', 'hospitals', '(phone IS NULL) = (phone_source IS NULL)')


def downgrade() -> None:
    op.drop_constraint('ck_hospitals_phone_source', 'hospitals', type_='check')
    op.drop_column('hospitals', 'phone_as_of')
    op.drop_column('hospitals', 'phone_source')
