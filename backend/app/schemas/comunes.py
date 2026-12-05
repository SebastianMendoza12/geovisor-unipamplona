"""Schemas compartidos de la API."""

from __future__ import annotations

from pydantic import BaseModel


class MensajeError(BaseModel):
    """Respuesta de error simple."""

    detail: str
