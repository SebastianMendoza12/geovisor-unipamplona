"""Entorno de Alembic.

Reglas del proyecto:
- Solo se administran las tablas de ``academico`` y ``cartografia`` que están
  representadas en ``app.models``.
- PostGIS, ``spatial_ref_sys``, ``public``, vistas, funciones, triggers y las
  tablas demo/legacy quedan fuera de la comparación automática.
- La migración base es idempotente y no elimina datos existentes.
"""

from __future__ import annotations

from logging.config import fileConfig
from typing import Any

from alembic import context
from sqlalchemy import engine_from_config, pool

from app import models  # noqa: F401  (registra los modelos en Base.metadata)
from app.core.config import get_settings
from app.db.base import Base

config = context.config
settings = get_settings()

# Alembic interpreta % como interpolación; se escapan por seguridad.
config.set_main_option("sqlalchemy.url", settings.database_url.replace("%", "%%"))

if config.config_file_name is not None:
    fileConfig(config.config_file_name)

target_metadata = Base.metadata

ESQUEMAS_GESTIONADOS = {"academico", "cartografia"}
TABLAS_GESTIONADAS = {
    f"{tabla.schema}.{tabla.name}" for tabla in target_metadata.tables.values()
}


def include_object(
    obj: Any,
    name: str | None,
    type_: str,
    reflected: bool,
    compare_to: Any,
) -> bool:
    """Filtra los objetos que Alembic no debe considerar en autogenerate."""
    if type_ == "schema":
        return name in ESQUEMAS_GESTIONADOS

    if type_ == "table":
        schema = getattr(obj, "schema", None)
        return schema in ESQUEMAS_GESTIONADOS and f"{schema}.{name}" in TABLAS_GESTIONADAS

    if type_ in {
        "column",
        "index",
        "unique_constraint",
        "foreign_key_constraint",
        "check_constraint",
    }:
        tabla = getattr(obj, "table", None)
        if tabla is not None:
            return f"{tabla.schema}.{tabla.name}" in TABLAS_GESTIONADAS
        return True

    # Vistas, secuencias, funciones y objetos del sistema se ignoran.
    return False


def run_migrations_offline() -> None:
    """Genera SQL sin conectarse a la base de datos."""
    context.configure(
        url=config.get_main_option("sqlalchemy.url"),
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
        include_schemas=True,
        include_object=include_object,
        compare_type=True,
        compare_server_default=False,
        version_table_schema="public",
    )

    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online() -> None:
    """Aplica las migraciones contra la base de datos configurada."""
    connectable = engine_from_config(
        config.get_section(config.config_ini_section, {}),
        prefix="sqlalchemy.",
        poolclass=pool.NullPool,
    )

    with connectable.connect() as connection:
        context.configure(
            connection=connection,
            target_metadata=target_metadata,
            include_schemas=True,
            include_object=include_object,
            compare_type=True,
            compare_server_default=False,
            version_table_schema="public",
        )

        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
