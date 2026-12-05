"""Schemas de capas geográficas y GeoJSON."""

from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field


class CapaInfo(BaseModel):
    """Metadatos de una capa disponible."""

    id: str
    nombre: str
    descripcion: str
    grupo: str
    tipo_geometria: str
    propiedades: list[str]
    demo: bool = False
    registros: int | None = None


class CapasCatalogoResponse(BaseModel):
    """Catálogo de capas con conteos."""

    total_capas: int
    total_registros: int
    capas: list[CapaInfo]


class GeoJSONFeatureCollection(BaseModel):
    """FeatureCollection GeoJSON entregada al mapa web."""

    type: Literal["FeatureCollection"] = "FeatureCollection"
    capas: list[str] = Field(default_factory=list)
    total_features: int
    features: list[dict[str, Any]] = Field(default_factory=list)
