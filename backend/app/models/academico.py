"""Modelos ORM de referencia del esquema ``academico``.

Los endpoints consultan mediante SQL explícito; estos modelos existen para
que Alembic conozca las tablas que administra y pueda comparar cambios
futuros sin tocar PostGIS ni los objetos externos al dominio.
"""

from __future__ import annotations

from datetime import time

from sqlalchemy import (
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    Time,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class Asignatura(Base):
    __tablename__ = "asignaturas"
    __table_args__ = (
        UniqueConstraint("codigo", name="asignaturas_codigo_key"),
        UniqueConstraint("nombre", name="asignaturas_nombre_key"),
        {"schema": "academico"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    codigo: Mapped[str | None] = mapped_column(String(30), nullable=True)
    nombre: Mapped[str] = mapped_column(String(150), nullable=False)


class Docente(Base):
    __tablename__ = "docentes"
    __table_args__ = (
        UniqueConstraint("nombre", name="docentes_nombre_key"),
        {"schema": "academico"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre: Mapped[str] = mapped_column(String(150), nullable=False)


class EspacioCatalogo(Base):
    __tablename__ = "espacios_catalogo"
    __table_args__ = (
        UniqueConstraint(
            "nomenclatura",
            name="espacios_catalogo_nomenclatura_key",
        ),
        Index("idx_catalogo_cartografia", "cartografia_espacio_id"),
        {"schema": "academico"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nomenclatura: Mapped[str] = mapped_column(String(30), nullable=False)
    edificio: Mapped[str] = mapped_column(String(100), nullable=False)
    tipo_recurso: Mapped[str] = mapped_column(String(50), nullable=False)
    capacidad: Mapped[int | None] = mapped_column(Integer, nullable=True)
    periodo: Mapped[str] = mapped_column(String(10), nullable=False)
    cartografia_espacio_id: Mapped[int | None] = mapped_column(
        ForeignKey("cartografia.salones_real.id", name="espacios_catalogo_cartografia_espacio_id_fkey"),
        nullable=True,
    )
    fuente: Mapped[str | None] = mapped_column(Text, nullable=True)
    observaciones: Mapped[str | None] = mapped_column(Text, nullable=True)


class Horario(Base):
    __tablename__ = "horarios"
    __table_args__ = (
        Index("idx_horarios_asignatura", "asignatura_id"),
        Index("idx_horarios_docente", "docente_id"),
        Index("idx_horarios_espacio_dia", "espacio_id", "dia", "hora_inicio"),
        {"schema": "academico"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    espacio_id: Mapped[int] = mapped_column(
        ForeignKey(
            "academico.espacios_catalogo.id",
            name="horarios_espacio_id_fkey",
            ondelete="RESTRICT",
        ),
        nullable=False,
    )
    asignatura_id: Mapped[int] = mapped_column(
        ForeignKey(
            "academico.asignaturas.id",
            name="horarios_asignatura_id_fkey",
            ondelete="RESTRICT",
        ),
        nullable=False,
    )
    docente_id: Mapped[int | None] = mapped_column(
        ForeignKey("academico.docentes.id", name="horarios_docente_id_fkey", ondelete="SET NULL"),
        nullable=True,
    )
    dia: Mapped[str] = mapped_column(String(10), nullable=False)
    hora_inicio: Mapped[time] = mapped_column(Time, nullable=False)
    hora_fin: Mapped[time] = mapped_column(Time, nullable=False)
    grupo: Mapped[str | None] = mapped_column(String(10), nullable=True)
    periodo: Mapped[str] = mapped_column(String(10), nullable=False)
    fuente: Mapped[str | None] = mapped_column(Text, nullable=True)
    observaciones: Mapped[str | None] = mapped_column(Text, nullable=True)
