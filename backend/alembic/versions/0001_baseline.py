"""baseline: extensión PostGIS y esquemas academico/cartografia

Revision ID: 0001_baseline
Revises:
Create Date: 2026-12-05

Esta migración es intencionalmente idempotente. El esquema físico del proyecto
se restaura desde ``database/campus_unipamplona.sql`` (tablas, vistas, funciones,
triggers y datos). Alembic se encarga de versionar los cambios futuros sobre las
tablas modeladas en ``app/models``, sin tocar PostGIS ni los objetos externos.

En una base ya restaurada se puede aplicar sin riesgo: ``CREATE EXTENSION IF NOT
EXISTS`` y ``CREATE SCHEMA IF NOT EXISTS`` no hacen nada si los objetos existen y
únicamente registran la versión en ``public.alembic_version``.
"""

from __future__ import annotations

from typing import Sequence, Union

from alembic import op

# revision identifiers, used by Alembic.
revision: str = "0001_baseline"
down_revision: Union[str, None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.execute("CREATE EXTENSION IF NOT EXISTS postgis")
    op.execute("CREATE SCHEMA IF NOT EXISTS academico")
    op.execute("CREATE SCHEMA IF NOT EXISTS cartografia")


def downgrade() -> None:
    # No se eliminan esquemas, tablas ni datos: el esquema físico se restaura
    # desde el dump y un downgrade destructivo podría borrar información real.
    pass
