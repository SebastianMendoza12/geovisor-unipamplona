"""Endpoints de capas geográficas en formato GeoJSON."""

from __future__ import annotations

from fastapi import APIRouter, HTTPException, Query

from app.api.deps import DBSession
from app.core.config import get_settings
from app.schemas.capas import CapasCatalogoResponse, GeoJSONFeatureCollection
from app.services import capas as capas_service

router = APIRouter(prefix="/geovisor", tags=["Geovisor"])
settings = get_settings()


def _resolver_incluir_demo(incluir_demo: bool | None) -> bool:
    return settings.exponer_capas_demo if incluir_demo is None else incluir_demo


@router.get(
    "/capas",
    response_model=GeoJSONFeatureCollection,
    summary="Capas del campus en GeoJSON",
    description=(
        "Devuelve una FeatureCollection con las capas geográficas habilitadas. "
        "Todas las geometrías se transforman de EPSG:9377 a EPSG:4326 antes de "
        "entregarse. Por defecto no se incluyen las capas demo/legacy."
    ),
)
def listar_capas(
    db: DBSession,
    capas: str | None = Query(
        default=None,
        description="Lista separada por comas de capas a incluir: campus,salones,vias.",
    ),
    bbox: str | None = Query(
        default=None,
        description="Filtro espacial minx,miny,maxx,maxy en EPSG:4326.",
        examples=["-72.66,7.38,-72.64,7.40"],
    ),
    limite: int = Query(
        default=5000,
        ge=1,
        le=20000,
        description="Máximo de registros por capa.",
    ),
    incluir_demo: bool | None = Query(
        default=None,
        description="Incluye capas demo/legacy. Si se omite, usa EXPONER_CAPAS_DEMO.",
    ),
) -> GeoJSONFeatureCollection:
    disponibles = capas_service.obtener_capas(_resolver_incluir_demo(incluir_demo))

    if capas:
        solicitadas = [nombre.strip() for nombre in capas.split(",") if nombre.strip()]
        ids_disponibles = {capa.id for capa in disponibles}
        no_encontradas = [nombre for nombre in solicitadas if nombre not in ids_disponibles]
        if no_encontradas:
            raise HTTPException(
                status_code=404,
                detail=f"Capas no encontradas o no habilitadas: {', '.join(no_encontradas)}.",
            )
        seleccion = [capa for capa in disponibles if capa.id in solicitadas]
    else:
        seleccion = disponibles

    try:
        bbox_validado = capas_service.parse_bbox(bbox)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc

    return capas_service.construir_feature_collection(
        db,
        capas=seleccion,
        bbox=bbox_validado,
        limite_por_capa=limite,
    )


@router.get(
    "/capas/catalogo",
    response_model=CapasCatalogoResponse,
    summary="Catálogo de capas disponibles",
    description="Lista las capas habilitadas con su conteo de registros y metadatos.",
)
def catalogo_capas(
    db: DBSession,
    incluir_demo: bool | None = Query(
        default=None,
        description="Incluye capas demo/legacy. Si se omite, usa EXPONER_CAPAS_DEMO.",
    ),
) -> CapasCatalogoResponse:
    disponibles = capas_service.obtener_capas(_resolver_incluir_demo(incluir_demo))
    return capas_service.catalogo_capas(db, disponibles)


@router.get(
    "/capas/{capa_id}",
    response_model=GeoJSONFeatureCollection,
    summary="Una capa específica en GeoJSON",
    description="Devuelve una única capa transformada a EPSG:4326.",
)
def obtener_capa(
    db: DBSession,
    capa_id: str,
    bbox: str | None = Query(
        default=None,
        description="Filtro espacial minx,miny,maxx,maxy en EPSG:4326.",
    ),
    limite: int = Query(default=5000, ge=1, le=20000, description="Máximo de registros."),
    incluir_demo: bool | None = Query(
        default=None,
        description="Permite consultar una capa demo/legacy.",
    ),
) -> GeoJSONFeatureCollection:
    capa = capas_service.buscar_capa(capa_id, _resolver_incluir_demo(incluir_demo))
    if capa is None:
        if capa_id in capas_service.CAPAS:
            raise HTTPException(
                status_code=404,
                detail=(
                    f"La capa '{capa_id}' es demo/legacy y está oculta. "
                    "Use incluir_demo=true para consultarla."
                ),
            )
        raise HTTPException(status_code=404, detail=f"Capa no encontrada: {capa_id}.")

    try:
        bbox_validado = capas_service.parse_bbox(bbox)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc

    return capas_service.construir_feature_collection(
        db,
        capas=[capa],
        bbox=bbox_validado,
        limite_por_capa=limite,
    )
