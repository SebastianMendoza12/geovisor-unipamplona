"""Modelos ORM de referencia de las capas reales de ``cartografia``.

Solo se modelan las tablas ``*_real`` porque son las que se consumen en
producción. Las tablas demo/legacy no se registran en los metadatos de
Alembic y quedan fuera del versionamiento.
"""

from __future__ import annotations

from decimal import Decimal

from geoalchemy2 import Geometry
from sqlalchemy import Index, Integer, Numeric, String
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base

SRID = 9377


def _indice_geom(nombre: str) -> Index:
    return Index(nombre, "geom", postgresql_using="gist")


class CampusReal(Base):
    __tablename__ = "campus_real"
    __table_args__ = (
        _indice_geom("campus_real_geom_geom_idx"),
        {"schema": "cartografia"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    oid_: Mapped[Decimal | None] = mapped_column(Numeric(10, 0), nullable=True)
    name: Mapped[str | None] = mapped_column(String(254), nullable=True)
    folderpath: Mapped[str | None] = mapped_column(String(254), nullable=True)
    symbolid: Mapped[Decimal | None] = mapped_column(Numeric(10, 0), nullable=True)
    altmode: Mapped[Decimal | None] = mapped_column(Numeric(5, 0), nullable=True)
    base: Mapped[Decimal | None] = mapped_column(Numeric(18, 11), nullable=True)
    clamped: Mapped[Decimal | None] = mapped_column(Numeric(5, 0), nullable=True)
    extruded: Mapped[Decimal | None] = mapped_column(Numeric(5, 0), nullable=True)
    snippet: Mapped[str | None] = mapped_column(String(254), nullable=True)
    popupinfo: Mapped[str | None] = mapped_column(String(254), nullable=True)
    shape_leng: Mapped[Decimal | None] = mapped_column(Numeric(18, 11), nullable=True)
    shape_area: Mapped[Decimal | None] = mapped_column(Numeric(18, 11), nullable=True)
    geom: Mapped[object | None] = mapped_column(
        Geometry(geometry_type="POLYGONZ", srid=SRID, spatial_index=False),
        nullable=True,
    )


class EdificioReal(Base):
    __tablename__ = "edificios_real"
    __table_args__ = (
        _indice_geom("edificios_real_geom_geom_idx"),
        {"schema": "cartografia"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre: Mapped[str | None] = mapped_column(String(50), nullable=True)
    tipo: Mapped[str | None] = mapped_column(String(50), nullable=True)
    num_pisos: Mapped[Decimal | None] = mapped_column(Numeric(5, 0), nullable=True)
    facultad: Mapped[str | None] = mapped_column(String(50), nullable=True)
    estado: Mapped[str | None] = mapped_column(String(50), nullable=True)
    observ: Mapped[str | None] = mapped_column(String(50), nullable=True)
    area: Mapped[Decimal | None] = mapped_column(Numeric(18, 11), nullable=True)
    geom: Mapped[object | None] = mapped_column(
        Geometry(geometry_type="MULTIPOLYGON", srid=SRID, spatial_index=False),
        nullable=True,
    )


class SalonReal(Base):
    __tablename__ = "salones_real"
    __table_args__ = (
        _indice_geom("salones_real_geom_geom_idx"),
        {"schema": "cartografia"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nomenclatu: Mapped[str | None] = mapped_column(String(20), nullable=True)
    nombre: Mapped[str | None] = mapped_column(String(80), nullable=True)
    bloque: Mapped[str | None] = mapped_column(String(50), nullable=True)
    edificio: Mapped[str | None] = mapped_column(String(80), nullable=True)
    piso: Mapped[Decimal | None] = mapped_column(Numeric(2, 0), nullable=True)
    tipo: Mapped[str | None] = mapped_column(String(30), nullable=True)
    capacidad: Mapped[Decimal | None] = mapped_column(Numeric(5, 0), nullable=True)
    area_m2: Mapped[Decimal | None] = mapped_column(Numeric(10, 6), nullable=True)
    geom: Mapped[object | None] = mapped_column(
        Geometry(geometry_type="POLYGON", srid=SRID, spatial_index=False),
        nullable=True,
    )


class SenderoReal(Base):
    __tablename__ = "senderos_real"
    __table_args__ = (
        _indice_geom("senderos_real_geom_geom_idx"),
        {"schema": "cartografia"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre: Mapped[str | None] = mapped_column(String(80), nullable=True)
    material: Mapped[str | None] = mapped_column(String(30), nullable=True)
    estado: Mapped[str | None] = mapped_column(String(15), nullable=True)
    long_m: Mapped[Decimal | None] = mapped_column(Numeric(10, 2), nullable=True)
    geom: Mapped[object | None] = mapped_column(
        Geometry(geometry_type="LINESTRING", srid=SRID, spatial_index=False),
        nullable=True,
    )


class ViaReal(Base):
    __tablename__ = "vias_real"
    __table_args__ = (
        _indice_geom("vias_real_geom_geom_idx"),
        {"schema": "cartografia"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre: Mapped[str | None] = mapped_column(String(80), nullable=True)
    tipo_via: Mapped[str | None] = mapped_column(String(25), nullable=True)
    superficie: Mapped[str | None] = mapped_column(String(25), nullable=True)
    estado: Mapped[str | None] = mapped_column(String(20), nullable=True)
    long_m: Mapped[Decimal | None] = mapped_column(Numeric(10, 2), nullable=True)
    geom: Mapped[object | None] = mapped_column(
        Geometry(geometry_type="LINESTRING", srid=SRID, spatial_index=False),
        nullable=True,
    )


class PuntoInteresReal(Base):
    __tablename__ = "puntosint_real"
    __table_args__ = (
        _indice_geom("puntosint_real_geom_geom_idx"),
        {"schema": "cartografia"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre: Mapped[str | None] = mapped_column(String(80), nullable=True)
    categoria: Mapped[str | None] = mapped_column(String(80), nullable=True)
    descripc: Mapped[str | None] = mapped_column(String(80), nullable=True)
    geom: Mapped[object | None] = mapped_column(
        Geometry(geometry_type="POINT", srid=SRID, spatial_index=False),
        nullable=True,
    )


class ZonaVerdeReal(Base):
    __tablename__ = "zonasverdes_real"
    __table_args__ = (
        _indice_geom("zonasverdes_real_geom_geom_idx"),
        {"schema": "cartografia"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre: Mapped[str | None] = mapped_column(String(80), nullable=True)
    tipo: Mapped[str | None] = mapped_column(String(80), nullable=True)
    estado: Mapped[str | None] = mapped_column(String(80), nullable=True)
    observacio: Mapped[str | None] = mapped_column(String(80), nullable=True)
    area: Mapped[Decimal | None] = mapped_column(Numeric(10, 2), nullable=True)
    geom: Mapped[object | None] = mapped_column(
        Geometry(geometry_type="MULTIPOLYGON", srid=SRID, spatial_index=False),
        nullable=True,
    )


class DeporteReal(Base):
    __tablename__ = "deportes_real"
    __table_args__ = (
        _indice_geom("deportes_real_geom_geom_idx"),
        {"schema": "cartografia"},
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre: Mapped[str | None] = mapped_column(String(50), nullable=True)
    tipo: Mapped[str | None] = mapped_column(String(50), nullable=True)
    estado: Mapped[str | None] = mapped_column(String(50), nullable=True)
    area: Mapped[Decimal | None] = mapped_column(Numeric(18, 11), nullable=True)
    geom: Mapped[object | None] = mapped_column(
        Geometry(geometry_type="MULTIPOLYGON", srid=SRID, spatial_index=False),
        nullable=True,
    )
