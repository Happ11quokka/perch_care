"""Add visit policy and phone consultation to hospitals

Revision ID: 047
Revises: 046
Create Date: 2026-12-24
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = '047'
down_revision: Union[str, None] = '046'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column('hospitals', sa.Column('visit_policy', sa.String(20), nullable=False, server_default='unknown'))
    op.add_column('hospitals', sa.Column('phone_consult', sa.String(10), nullable=False, server_default='unknown'))
    op.create_check_constraint(
        'ck_hospitals_visit', 'hospitals',
        "(visit_policy = 'unknown' AND phone_consult = 'unknown') OR verification_status = 'confirmed'")


def downgrade() -> None:
    op.drop_constraint('ck_hospitals_visit', 'hospitals', type_='check')
    op.drop_column('hospitals', 'phone_consult')
    op.drop_column('hospitals', 'visit_policy')
