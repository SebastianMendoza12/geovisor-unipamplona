"""Schemas de consulta de horarios."""

from __future__ import annotations

from datetime import time
from typing import Any

from pydantic import BaseModel, Field


class HorarioItem(BaseModel):
    """Franja horaria vinculada al espacio y a su polígono."""

    espacio: str
    edificio: str | None = None
    tipo_recurso: str | None = None
    capacidad: int | None = None
    codigo_asignatura: str | None = None
    asignatura: str
    docente: str | None = None
    dia: str
    hora_inicio: time
    hora_fin: time
    grupo: str | None = None
    periodo: str
    cartografia_espacio_id: int | None = None
    bloque: str | None = None
    piso: int | None = None
    geometria: dict[str, Any] | None = None
    centro: dict[str, Any] | None = None


class HorariosResponse(BaseModel):
    """Respuesta de horarios, incluida la información para estados vacíos."""

    total: int
    periodo: str | None = None
    periodos_disponibles: list[str] = Field(default_factory=list)
    espacio_encontrado: bool | None = None
    mensaje: str | None = None
    items: list[HorarioItem] = Field(default_factory=list)
