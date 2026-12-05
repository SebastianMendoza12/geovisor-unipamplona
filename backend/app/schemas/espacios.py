"""Schemas de consulta de espacios/salones."""

from __future__ import annotations

from typing import Any

from pydantic import BaseModel, Field


class EspacioItem(BaseModel):
    """Espacio del catálogo académico enriquecido con cartografía."""

    id: int
    nomenclatura: str
    edificio: str | None = None
    tipo_recurso: str | None = None
    capacidad: int | None = None
    periodo: str | None = None
    cartografia_espacio_id: int | None = None
    bloque: str | None = None
    edificio_cartografia: str | None = None
    piso: int | None = None
    tipo_cartografia: str | None = None
    area_m2: float | None = None
    total_horarios: int = 0
    geometria: dict[str, Any] | None = None
    centro: dict[str, Any] | None = None


class EspaciosResponse(BaseModel):
    """Listado paginado de espacios."""

    total: int
    items: list[EspacioItem] = Field(default_factory=list)
