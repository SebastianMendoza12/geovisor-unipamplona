"""Configuración central del backend.

Los valores se leen del entorno o del archivo ``backend/.env``. El archivo
``.env`` nunca se versiona; ``.env.example`` documenta las variables.
"""

from __future__ import annotations

from functools import lru_cache
from pathlib import Path

from pydantic import Field, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

BASE_DIR = Path(__file__).resolve().parents[2]  # .../backend


class Settings(BaseSettings):
    """Parámetros de configuración de la aplicación."""

    model_config = SettingsConfigDict(
        env_file=str(BASE_DIR / ".env"),
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    app_name: str = "Geovisor Campus Unipamplona"
    app_env: str = "development"
    debug: bool = False
    api_v1_prefix: str = "/api/v1"

    database_url: str = (
        "postgresql+psycopg://postgres:postgres@localhost:5432/campus_unipamplona"
    )

    cors_origins: str = "http://localhost:5173,http://127.0.0.1:5173"

    srid_almacenamiento: int = Field(default=9377, gt=0)
    srid_salida: int = Field(default=4326, gt=0)
    exponer_capas_demo: bool = False

    @field_validator("database_url")
    @classmethod
    def normalizar_driver_postgres(cls, value: str) -> str:
        """Adapta URLs clásicas de PostgreSQL al driver psycopg 3."""
        value = value.strip()
        if value.startswith("postgres://"):
            return value.replace("postgres://", "postgresql+psycopg://", 1)
        if value.startswith("postgresql://"):
            return value.replace("postgresql://", "postgresql+psycopg://", 1)
        return value

    @property
    def cors_origins_list(self) -> list[str]:
        """Convierte ``CORS_ORIGINS`` en una lista limpia de orígenes."""
        valor = self.cors_origins.strip()
        if valor.startswith("[") and valor.endswith("]"):
            valor = valor[1:-1]
        return [
            origen.strip().strip("\"'")
            for origen in valor.split(",")
            if origen.strip().strip("\"'")
        ]


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Devuelve una única instancia de configuración por proceso."""
    return Settings()
