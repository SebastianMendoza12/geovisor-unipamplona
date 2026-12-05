"""Routers de los endpoints de la versión 1."""

from fastapi import APIRouter

from app.api.v1.endpoints import espacios, geovisor, horarios, salud

api_router = APIRouter()
api_router.include_router(salud.router)
api_router.include_router(geovisor.router)
api_router.include_router(espacios.router)
api_router.include_router(horarios.router)
