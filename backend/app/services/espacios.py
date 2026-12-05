"""Consulta de espacios/salones del catálogo académico."""

from __future__ import annotations

import json
from typing import Any

from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.config import get_settings

settings = get_settings()


def _parse_geojson(valor: str | None) -> dict[str, Any] | None:
    return json.loads(valor) if valor else None


def _to_int(valor: Any) -> int | None:
    return int(valor) if valor is not None else None


def _to_float(valor: Any) -> float | None:
    return float(valor) if valor is not None else None


def _construir_filtros(
    bloque: str | None,
    edificio: str | None,
    tipo: str | None,
    codigo: str | None,
    q: str | None,
    periodo: str | None,
) -> tuple[str, dict[str, Any]]:
    """Construye condiciones parametrizadas para evitar inyección SQL."""
    condiciones: list[str] = []
    params: dict[str, Any] = {}

    if bloque:
        condiciones.append("sr.bloque ILIKE :bloque")
        params["bloque"] = f"%{bloque.strip()}%"

    if edificio:
        condiciones.append("(ec.edificio ILIKE :edificio OR sr.edificio ILIKE :edificio)")
        params["edificio"] = f"%{edificio.strip()}%"

    if tipo:
        condiciones.append("(ec.tipo_recurso ILIKE :tipo OR sr.tipo ILIKE :tipo)")
        params["tipo"] = f"%{tipo.strip()}%"

    if codigo:
        condiciones.append(
            "(ec.nomenclatura ILIKE :codigo "
            "OR sr.nomenclatu ILIKE :codigo "
            "OR sr.nombre ILIKE :codigo)"
        )
        params["codigo"] = f"%{codigo.strip()}%"

    if q:
        condiciones.append(
            "(ec.nomenclatura ILIKE :q "
            "OR ec.edificio ILIKE :q "
            "OR ec.tipo_recurso ILIKE :q "
            "OR sr.nomenclatu ILIKE :q "
            "OR sr.nombre ILIKE :q "
            "OR sr.bloque ILIKE :q "
            "OR sr.edificio ILIKE :q)"
        )
        params["q"] = f"%{q.strip()}%"

    if periodo:
        condiciones.append("ec.periodo = :periodo")
        params["periodo"] = periodo.strip()

    where = f" WHERE {' AND '.join(condiciones)}" if condiciones else ""
    return where, params


def listar_espacios(
    db: Session,
    bloque: str | None = None,
    edificio: str | None = None,
    tipo: str | None = None,
    codigo: str | None = None,
    q: str | None = None,
    periodo: str | None = None,
    limite: int = 100,
    desplazamiento: int = 0,
) -> dict[str, Any]:
    """Devuelve el catálogo paginado, enriquecido con la geometría del salón."""
    where, params = _construir_filtros(bloque, edificio, tipo, codigo, q, periodo)

    total = int(
        db.execute(
            text(
                "SELECT count(*) "
                "FROM academico.espacios_catalogo ec "
                "LEFT JOIN cartografia.salones_real sr "
                "  ON sr.id = ec.cartografia_espacio_id"
                f"{where}"
            ),
            params,
        ).scalar_one()
    )

    filtro_periodo_horarios = ""
    if periodo:
        filtro_periodo_horarios = " AND h.periodo = :periodo_horarios"
        params["periodo_horarios"] = periodo.strip()

    sql = f"""
        SELECT
            ec.id,
            ec.nomenclatura,
            ec.edificio,
            ec.tipo_recurso,
            ec.capacidad,
            ec.periodo,
            ec.cartografia_espacio_id,
            sr.bloque,
            sr.edificio AS edificio_cartografia,
            sr.piso,
            sr.tipo AS tipo_cartografia,
            sr.area_m2,
            (
                SELECT count(*)
                FROM academico.horarios h
                WHERE h.espacio_id = ec.id
                {filtro_periodo_horarios}
            ) AS total_horarios,
            ST_AsGeoJSON(
                ST_Force2D(ST_Transform(sr.geom, :srid_salida)), 9
            ) AS geometria,
            ST_AsGeoJSON(
                ST_Force2D(ST_Transform(ST_PointOnSurface(sr.geom), :srid_salida)), 9
            ) AS centro
        FROM academico.espacios_catalogo ec
        LEFT JOIN cartografia.salones_real sr
          ON sr.id = ec.cartografia_espacio_id
        {where}
        ORDER BY ec.nomenclatura, ec.id
        LIMIT :limite OFFSET :desplazamiento
    """

    params.update(
        {
            "srid_salida": settings.srid_salida,
            "limite": limite,
            "desplazamiento": desplazamiento,
        }
    )

    filas = db.execute(text(sql), params).mappings().all()
    items = [
        {
            "id": fila["id"],
            "nomenclatura": fila["nomenclatura"],
            "edificio": fila["edificio"],
            "tipo_recurso": fila["tipo_recurso"],
            "capacidad": _to_int(fila["capacidad"]),
            "periodo": fila["periodo"],
            "cartografia_espacio_id": fila["cartografia_espacio_id"],
            "bloque": fila["bloque"],
            "edificio_cartografia": fila["edificio_cartografia"],
            "piso": _to_int(fila["piso"]),
            "tipo_cartografia": fila["tipo_cartografia"],
            "area_m2": _to_float(fila["area_m2"]),
            "total_horarios": int(fila["total_horarios"]),
            "geometria": _parse_geojson(fila["geometria"]),
            "centro": _parse_geojson(fila["centro"]),
        }
        for fila in filas
    ]

    return {"total": total, "items": items}
