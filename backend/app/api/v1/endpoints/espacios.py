"""Endpoint de consulta de espacios/salones."""

from __future__ import annotations

from fastapi import APIRouter, Query

from app.api.deps import DBSession
from app.schemas.espacios import EspaciosResponse
from app.services import espacios as espacios_service

router = APIRouter(prefix="/espacios", tags=["Espacios"])


@router.get(
    "",
    response_model=EspaciosResponse,
    summary="Lista espacios/salones disponibles",
    description=(
        "Consulta el catálogo académico de espacios y lo enriquece con la "
        "geometría de cartografia.salones_real. Permite filtrar por bloque, "
        "edificio, tipo o código/nomenclatura (por ejemplo MF107)."
    ),
)
def listar_espacios(
    db: DBSession,
    bloque: str | None = Query(
        default=None,
        description="Bloque, por ejemplo MF.",
        examples=["MF"],
    ),
    edificio: str | None = Query(
        default=None,
        description="Nombre del edificio (búsqueda parcial).",
        examples=["Marco Fidel"],
    ),
    tipo: str | None = Query(
        default=None,
        description="Tipo de espacio o recurso (aula, laboratorio, etc.).",
        examples=["laboratorio"],
    ),
    codigo: str | None = Query(
        default=None,
        description="Nomenclatura o código del salón (búsqueda parcial).",
        examples=["MF107"],
    ),
    q: str | None = Query(default=None, description="Búsqueda general."),
    periodo: str | None = Query(
        default=None,
        description="Periodo académico.",
        examples=["2026-2"],
    ),
    limite: int = Query(default=100, ge=1, le=1000, description="Máximo de resultados."),
    desplazamiento: int = Query(default=0, ge=0, description="Registros a omitir."),
) -> EspaciosResponse:
    return espacios_service.listar_espacios(
        db,
        bloque=bloque,
        edificio=edificio,
        tipo=tipo,
        codigo=codigo,
        q=q,
        periodo=periodo,
        limite=limite,
        desplazamiento=desplazamiento,
    )
