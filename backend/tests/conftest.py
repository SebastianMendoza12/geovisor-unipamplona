"""Fixtures de pruebas de integración.

Las pruebas usan la base de datos real configurada en ``backend/.env``. Si la
base no está disponible, se omiten en lugar de fallar para permitir ejecutar
el resto de verificaciones estáticas.
"""

from __future__ import annotations

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import text

from app.db.session import engine
from app.main import app


@pytest.fixture(scope="session", autouse=True)
def requerir_base_de_datos() -> None:
    """Omite la sesión completa si PostgreSQL/PostGIS no está disponible."""
    try:
        with engine.connect() as conexion:
            conexion.execute(text("SELECT 1"))
            conexion.execute(text("SELECT PostGIS_Version()"))
    except Exception as exc:  # pragma: no cover - depende del entorno
        pytest.skip(f"Base de datos no disponible: {exc}", allow_module_level=True)


@pytest.fixture(scope="session")
def client() -> TestClient:
    with TestClient(app) as cliente:
        yield cliente
