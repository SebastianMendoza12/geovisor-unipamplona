"""Base declarativa de SQLAlchemy para los modelos de referencia."""

from __future__ import annotations

from sqlalchemy.orm import DeclarativeBase


class Base(DeclarativeBase):
    """Metadatos compartidos por todos los modelos."""

    pass
