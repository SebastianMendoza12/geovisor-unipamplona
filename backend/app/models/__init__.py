"""Registro de modelos para que Alembic construya los metadatos."""

from app.models.academico import Asignatura, Docente, EspacioCatalogo, Horario
from app.models.cartografia import (
    CampusReal,
    DeporteReal,
    EdificioReal,
    PuntoInteresReal,
    SalonReal,
    SenderoReal,
    ViaReal,
    ZonaVerdeReal,
)

__all__ = [
    "Asignatura",
    "CampusReal",
    "DeporteReal",
    "Docente",
    "EdificioReal",
    "EspacioCatalogo",
    "Horario",
    "PuntoInteresReal",
    "SalonReal",
    "SenderoReal",
    "ViaReal",
    "ZonaVerdeReal",
]
