"""Aplicación FastAPI del Geovisor Campus Unipamplona."""

from __future__ import annotations

import logging

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1.router import api_router
from app.core.config import get_settings

settings = get_settings()

logging.basicConfig(
    level=logging.DEBUG if settings.debug else logging.INFO,
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
)

app = FastAPI(
    title=settings.app_name,
    version="0.2.0",
    description=(
        "API del geovisor del campus de la Universidad de Pamplona. "
        "Expone capas cartográficas en GeoJSON (EPSG:4326) y consultas de "
        "espacios y horarios académicos."
    ),
    openapi_tags=[
        {"name": "Salud", "description": "Estado del servicio."},
        {"name": "Geovisor", "description": "Capas geográficas del campus."},
        {"name": "Espacios", "description": "Catálogo de salones y espacios."},
        {
            "name": "Horarios",
            "description": "Horarios académicos por espacio, asignatura o docente.",
        },
    ],
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins_list,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(api_router, prefix=settings.api_v1_prefix)


@app.get("/", tags=["Raíz"], summary="Información de la aplicación")
def raiz() -> dict[str, str]:
    return {
        "aplicacion": settings.app_name,
        "version": "0.2.0",
        "documentacion": "/docs",
        "salud": f"{settings.api_v1_prefix}/salud",
        "capas": f"{settings.api_v1_prefix}/geovisor/capas",
        "espacios": f"{settings.api_v1_prefix}/espacios",
        "horarios": f"{settings.api_v1_prefix}/horarios",
    }
