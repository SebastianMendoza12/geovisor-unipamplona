"""Endpoint de salud del servicio."""

from __future__ import annotations

import logging

from fastapi import APIRouter, HTTPException
from sqlalchemy import text

from app.api.deps import DBSession
from app.core.config import get_settings

router = APIRouter(tags=["Salud"])
settings = get_settings()
logger = logging.getLogger(__name__)


@router.get(
    "/salud",
    summary="Estado del servicio y de PostGIS",
    description=(
        "Comprueba la conexión a PostgreSQL/PostGIS y la disponibilidad del "
        "SRID de almacenamiento configurado."
    ),
)
def salud(db: DBSession) -> dict[str, object]:
    try:
        db.execute(text("SELECT 1"))
        postgis_version = db.execute(text("SELECT PostGIS_Version()")).scalar_one()
        srid_disponible = bool(
            db.execute(
                text("SELECT EXISTS (SELECT 1 FROM spatial_ref_sys WHERE srid = :srid)"),
                {"srid": settings.srid_almacenamiento},
            ).scalar_one()
        )
        return {
            "estado": "ok",
            "aplicacion": settings.app_name,
            "base_de_datos": "conectada",
            "postgis": postgis_version,
            "srid_almacenamiento": settings.srid_almacenamiento,
            "srid_disponible": srid_disponible,
            "srid_salida": settings.srid_salida,
        }
    except Exception as exc:  # pragma: no cover - depende del entorno
        logger.exception("No fue posible verificar la base de datos")
        raise HTTPException(
            status_code=503,
            detail="No fue posible conectar con la base de datos PostGIS.",
        ) from exc
