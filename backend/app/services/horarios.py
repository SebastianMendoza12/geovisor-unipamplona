"""Consulta de horarios académicos enriquecidos con el polígono del salón."""

from __future__ import annotations

import json
import unicodedata
from typing import Any

from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.config import get_settings

settings = get_settings()

DIAS_SEMANA = ("Lunes", "Martes", "Miercoles", "Jueves", "Viernes", "Sabado")

_ORDEN_DIAS = " ".join(
    f"WHEN '{dia}' THEN {indice}" for indice, dia in enumerate(DIAS_SEMANA, start=1)
)


def normalizar_dia(dia: str) -> str:
    """Acepta tildes y mayúsculas: ``miércoles`` -> ``Miercoles``."""
    sin_tildes = "".join(
        caracter
        for caracter in unicodedata.normalize("NFKD", dia)
        if not unicodedata.combining(caracter)
    )
    valor = sin_tildes.strip().capitalize()
    if valor not in DIAS_SEMANA:
        raise ValueError(
            f"Día inválido: {dia!r}. Valores permitidos: {', '.join(DIAS_SEMANA)}."
        )
    return valor


def _clave_periodo(periodo: str) -> tuple[int, ...]:
    """Ordena periodos como ``2026-2`` < ``2026-10`` de forma numérica."""
    partes: list[int] = []
    for parte in periodo.replace("_", "-").split("-"):
        try:
            partes.append(int(parte))
        except ValueError:
            partes.append(0)
    return tuple(partes)


def _parse_geojson(valor: str | None) -> dict[str, Any] | None:
    return json.loads(valor) if valor else None


def _to_int(valor: Any) -> int | None:
    return int(valor) if valor is not None else None


def periodos_disponibles(db: Session) -> list[str]:
    """Lista los periodos con horarios, del más reciente al más antiguo."""
    periodos = db.execute(
        text("SELECT DISTINCT periodo FROM academico.horarios WHERE periodo IS NOT NULL")
    ).scalars().all()
    return sorted(periodos, key=_clave_periodo, reverse=True)


def resolver_periodo(db: Session, periodo: str | None, periodos: list[str]) -> str | None:
    """Si no se indica periodo, usa el más reciente registrado."""
    if periodo:
        return periodo.strip()
    return periodos[0] if periodos else None


def _construir_filtros(
    periodo: str | None,
    espacio: str | None,
    asignatura: str | None,
    docente: str | None,
    dia: str | None,
    grupo: str | None,
) -> tuple[str, dict[str, Any]]:
    condiciones: list[str] = []
    params: dict[str, Any] = {}

    if periodo:
        condiciones.append("v.periodo = :periodo")
        params["periodo"] = periodo

    if espacio:
        condiciones.append("v.espacio ILIKE :espacio")
        params["espacio"] = f"%{espacio.strip()}%"

    if asignatura:
        condiciones.append(
            "(v.asignatura ILIKE :asignatura OR v.codigo_asignatura ILIKE :asignatura)"
        )
        params["asignatura"] = f"%{asignatura.strip()}%"

    if docente:
        condiciones.append("v.docente ILIKE :docente")
        params["docente"] = f"%{docente.strip()}%"

    if dia:
        condiciones.append("v.dia = :dia")
        params["dia"] = dia

    if grupo:
        condiciones.append("v.grupo ILIKE :grupo")
        params["grupo"] = f"%{grupo.strip()}%"

    where = f" WHERE {' AND '.join(condiciones)}" if condiciones else ""
    return where, params


def consultar_horarios(
    db: Session,
    espacio: str | None = None,
    asignatura: str | None = None,
    docente: str | None = None,
    dia: str | None = None,
    grupo: str | None = None,
    periodo: str | None = None,
    limite: int = 500,
    desplazamiento: int = 0,
) -> dict[str, Any]:
    """Consulta ``academico.v_horarios_detalle`` y adjunta la geometría."""
    periodos = periodos_disponibles(db)
    periodo_resuelto = resolver_periodo(db, periodo, periodos)
    where, params = _construir_filtros(
        periodo=periodo_resuelto,
        espacio=espacio,
        asignatura=asignatura,
        docente=docente,
        dia=dia,
        grupo=grupo,
    )

    espacio_encontrado: bool | None = None
    if espacio:
        espacio_encontrado = bool(
            db.execute(
                text(
                    "SELECT EXISTS ("
                    "SELECT 1 FROM academico.espacios_catalogo "
                    "WHERE nomenclatura ILIKE :espacio"
                    ")"
                ),
                {"espacio": f"%{espacio.strip()}%"},
            ).scalar_one()
        )

    total = int(
        db.execute(
            text(f"SELECT count(*) FROM academico.v_horarios_detalle v{where}"),
            params,
        ).scalar_one()
    )

    sql = f"""
        SELECT
            v.espacio,
            v.edificio,
            v.tipo_recurso,
            v.capacidad,
            v.codigo_asignatura,
            v.asignatura,
            v.docente,
            v.dia,
            v.hora_inicio,
            v.hora_fin,
            v.grupo,
            v.periodo,
            v.cartografia_espacio_id,
            sr.bloque,
            sr.piso,
            ST_AsGeoJSON(
                ST_Force2D(ST_Transform(sr.geom, :srid_salida)), 9
            ) AS geometria,
            ST_AsGeoJSON(
                ST_Force2D(ST_Transform(ST_PointOnSurface(sr.geom), :srid_salida)), 9
            ) AS centro
        FROM academico.v_horarios_detalle v
        LEFT JOIN cartografia.salones_real sr
          ON sr.id = v.cartografia_espacio_id
        {where}
        ORDER BY
            CASE v.dia {_ORDEN_DIAS} ELSE 7 END,
            v.hora_inicio,
            v.espacio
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
            "espacio": fila["espacio"],
            "edificio": fila["edificio"],
            "tipo_recurso": fila["tipo_recurso"],
            "capacidad": _to_int(fila["capacidad"]),
            "codigo_asignatura": fila["codigo_asignatura"],
            "asignatura": fila["asignatura"],
            "docente": fila["docente"],
            "dia": fila["dia"],
            "hora_inicio": fila["hora_inicio"],
            "hora_fin": fila["hora_fin"],
            "grupo": fila["grupo"],
            "periodo": fila["periodo"],
            "cartografia_espacio_id": fila["cartografia_espacio_id"],
            "bloque": fila["bloque"],
            "piso": _to_int(fila["piso"]),
            "geometria": _parse_geojson(fila["geometria"]),
            "centro": _parse_geojson(fila["centro"]),
        }
        for fila in filas
    ]

    mensaje: str | None = None
    if total == 0:
        if not periodos:
            mensaje = "No hay horarios cargados en la base de datos."
        elif espacio and espacio_encontrado is False:
            mensaje = f"No existe un espacio que coincida con '{espacio}'."
        elif espacio:
            mensaje = (
                f"El espacio '{espacio}' no tiene horarios registrados "
                f"en el periodo {periodo_resuelto}."
            )
        else:
            mensaje = (
                "No se encontraron horarios para los filtros indicados "
                f"en el periodo {periodo_resuelto}."
            )

    return {
        "total": total,
        "periodo": periodo_resuelto,
        "periodos_disponibles": periodos,
        "espacio_encontrado": espacio_encontrado,
        "mensaje": mensaje,
        "items": items,
    }
