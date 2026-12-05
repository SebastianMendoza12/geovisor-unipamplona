"""Endpoint de consulta de horarios académicos."""

from __future__ import annotations

from fastapi import APIRouter, HTTPException, Query

from app.api.deps import DBSession
from app.schemas.horarios import HorariosResponse
from app.services import horarios as horarios_service

router = APIRouter(prefix="/horarios", tags=["Horarios"])


@router.get(
    "",
    response_model=HorariosResponse,
    summary="Consulta horarios por salón, asignatura o docente",
    description=(
        "Reutiliza academico.v_horarios_detalle y vincula cada registro con el "
        "polígono del salón en cartografia.salones_real. Si no se envía periodo, "
        "se usa el más reciente. Una respuesta vacía devuelve total=0 y un "
        "mensaje para que el frontend pueda mostrarlo."
    ),
)
def consultar_horarios(
    db: DBSession,
    espacio: str | None = Query(
        default=None,
        description="Nomenclatura o código del salón (búsqueda parcial).",
        examples=["MF107"],
    ),
    asignatura: str | None = Query(
        default=None,
        description="Nombre o código de la asignatura (búsqueda parcial).",
        examples=["BASE DE DATOS"],
    ),
    docente: str | None = Query(
        default=None,
        description="Nombre del docente (búsqueda parcial).",
    ),
    dia: str | None = Query(
        default=None,
        description="Día de la semana. Acepta mayúsculas y tildes.",
        examples=["Miércoles"],
    ),
    grupo: str | None = Query(default=None, description="Grupo o sección.", examples=["A"]),
    periodo: str | None = Query(
        default=None,
        description="Periodo académico.",
        examples=["2026-2"],
    ),
    limite: int = Query(default=500, ge=1, le=2000, description="Máximo de resultados."),
    desplazamiento: int = Query(default=0, ge=0, description="Registros a omitir."),
) -> HorariosResponse:
    dia_normalizado: str | None = None
    if dia:
        try:
            dia_normalizado = horarios_service.normalizar_dia(dia)
        except ValueError as exc:
            raise HTTPException(status_code=422, detail=str(exc)) from exc

    return horarios_service.consultar_horarios(
        db,
        espacio=espacio,
        asignatura=asignatura,
        docente=docente,
        dia=dia_normalizado,
        grupo=grupo,
        periodo=periodo,
        limite=limite,
        desplazamiento=desplazamiento,
    )
