"""Catálogo de capas y construcción de GeoJSON.

Las tablas con sufijo ``_real`` son la fuente de producción: contienen el
levantamiento real del campus y ``salones_real`` es la tabla referenciada por
``academico.espacios_catalogo``. Las tablas sin sufijo son datos demo/legacy y
solo se exponen cuando se solicitan explícitamente.

Todas las geometrías se almacenan en EPSG:9377 y se transforman a EPSG:4326
antes de serializarse como GeoJSON.
"""

from __future__ import annotations

import json
from dataclasses import dataclass
from typing import Any

from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.config import get_settings

settings = get_settings()


@dataclass(frozen=True)
class CapaDef:
    """Definición declarativa de una capa geográfica."""

    id: str
    nombre: str
    descripcion: str
    grupo: str
    tabla: str
    id_columna: str
    tipo_geometria: str
    propiedades: tuple[str, ...]
    demo: bool = False


# Orden de presentación en el panel de capas del frontend.
CAPAS: dict[str, CapaDef] = {
    "campus": CapaDef(
        id="campus",
        nombre="Campus",
        descripcion="Límite del campus universitario.",
        grupo="Base",
        tabla="cartografia.campus_real",
        id_columna="id",
        tipo_geometria="Polygon",
        propiedades=("name", "shape_area"),
    ),
    "edificios": CapaDef(
        id="edificios",
        nombre="Edificios",
        descripcion="Edificaciones del campus con uso, facultad y estado.",
        grupo="Infraestructura",
        tabla="cartografia.edificios_real",
        id_columna="id",
        tipo_geometria="MultiPolygon",
        propiedades=("nombre", "tipo", "num_pisos", "facultad", "estado", "observ", "area"),
    ),
    "salones": CapaDef(
        id="salones",
        nombre="Salones",
        descripcion="Salones y aulas georreferenciadas del campus.",
        grupo="Infraestructura",
        tabla="cartografia.salones_real",
        id_columna="id",
        tipo_geometria="Polygon",
        propiedades=(
            "nomenclatu",
            "nombre",
            "bloque",
            "edificio",
            "piso",
            "tipo",
            "capacidad",
            "area_m2",
        ),
    ),
    "senderos": CapaDef(
        id="senderos",
        nombre="Senderos",
        descripcion="Senderos peatonales y escaleras del campus.",
        grupo="Movilidad",
        tabla="cartografia.senderos_real",
        id_columna="id",
        tipo_geometria="LineString",
        propiedades=("nombre", "material", "estado", "long_m"),
    ),
    "vias": CapaDef(
        id="vias",
        nombre="Vías",
        descripcion="Vías vehiculares del campus.",
        grupo="Movilidad",
        tabla="cartografia.vias_real",
        id_columna="id",
        tipo_geometria="LineString",
        propiedades=("nombre", "tipo_via", "superficie", "estado", "long_m"),
    ),
    "puntos_interes": CapaDef(
        id="puntos_interes",
        nombre="Puntos de interés",
        descripcion="Entradas, cafeterías, parqueaderos y otros puntos de interés.",
        grupo="Servicios",
        tabla="cartografia.puntosint_real",
        id_columna="id",
        tipo_geometria="Point",
        propiedades=("nombre", "categoria", "descripc"),
    ),
    "zonas_verdes": CapaDef(
        id="zonas_verdes",
        nombre="Zonas verdes",
        descripcion="Áreas verdes y bosques del campus.",
        grupo="Ambiente",
        tabla="cartografia.zonasverdes_real",
        id_columna="id",
        tipo_geometria="MultiPolygon",
        propiedades=("nombre", "tipo", "estado", "observacio", "area"),
    ),
    "deportes": CapaDef(
        id="deportes",
        nombre="Escenarios deportivos",
        descripcion="Canchas, piscina y demás escenarios deportivos.",
        grupo="Deporte",
        tabla="cartografia.deportes_real",
        id_columna="id",
        tipo_geometria="MultiPolygon",
        propiedades=("nombre", "tipo", "estado", "area"),
    ),
    # Capas demo/legacy: no se consumen en producción.
    "bloques": CapaDef(
        id="bloques",
        nombre="Bloques (demo)",
        descripcion="Bloques sintéticos de prueba.",
        grupo="Demo",
        tabla="cartografia.bloques",
        id_columna="gid",
        tipo_geometria="MultiPolygon",
        propiedades=("codigo", "nombre", "descripcion", "num_pisos", "area_m2"),
        demo=True,
    ),
    "espacios_demo": CapaDef(
        id="espacios_demo",
        nombre="Espacios (demo)",
        descripcion="Espacios sintéticos de prueba.",
        grupo="Demo",
        tabla="cartografia.espacios",
        id_columna="gid",
        tipo_geometria="MultiPolygon",
        propiedades=("codigo", "nombre", "tipo", "piso", "capacidad", "area_m2"),
        demo=True,
    ),
    "puntos_interes_demo": CapaDef(
        id="puntos_interes_demo",
        nombre="Puntos de interés (demo)",
        descripcion="Puntos de interés sintéticos de prueba.",
        grupo="Demo",
        tabla="cartografia.puntos_interes",
        id_columna="gid",
        tipo_geometria="Point",
        propiedades=("nombre", "categoria", "descripcion"),
        demo=True,
    ),
    "vias_demo": CapaDef(
        id="vias_demo",
        nombre="Vías (demo)",
        descripcion="Vías sintéticas de prueba.",
        grupo="Demo",
        tabla="cartografia.vias",
        id_columna="gid",
        tipo_geometria="MultiLineString",
        propiedades=("nombre", "tipo", "longitud_m"),
        demo=True,
    ),
    "limite_campus": CapaDef(
        id="limite_campus",
        nombre="Límite de campus (demo)",
        descripcion="Límite sintético de prueba.",
        grupo="Demo",
        tabla="cartografia.limite_campus",
        id_columna="gid",
        tipo_geometria="MultiPolygon",
        propiedades=("nombre", "area_m2"),
        demo=True,
    ),
}


def obtener_capas(incluir_demo: bool = False) -> list[CapaDef]:
    """Devuelve las capas habilitadas, conservando el orden del catálogo."""
    return [capa for capa in CAPAS.values() if incluir_demo or not capa.demo]


def buscar_capa(capa_id: str, incluir_demo: bool = False) -> CapaDef | None:
    """Busca una capa por identificador."""
    capa = CAPAS.get(capa_id)
    if capa is None or (capa.demo and not incluir_demo):
        return None
    return capa


def parse_bbox(bbox: str | None) -> tuple[float, float, float, float] | None:
    """Valida un bbox ``minx,miny,maxx,maxy`` expresado en EPSG:4326."""
    if bbox is None or not bbox.strip():
        return None

    partes = [parte.strip() for parte in bbox.split(",")]
    if len(partes) != 4:
        raise ValueError("El parámetro bbox debe tener cuatro valores: minx,miny,maxx,maxy.")

    try:
        minx, miny, maxx, maxy = (float(parte) for parte in partes)
    except ValueError as exc:
        raise ValueError("El parámetro bbox contiene valores que no son numéricos.") from exc

    if minx >= maxx or miny >= maxy:
        raise ValueError("El bbox debe cumplir minx < maxx y miny < maxy.")
    if not (-180 <= minx <= 180 and -180 <= maxx <= 180):
        raise ValueError("Las longitudes del bbox deben estar entre -180 y 180.")
    if not (-90 <= miny <= 90 and -90 <= maxy <= 90):
        raise ValueError("Las latitudes del bbox deben estar entre -90 y 90.")

    return minx, miny, maxx, maxy


def construir_feature_collection(
    db: Session,
    capas: list[CapaDef],
    bbox: tuple[float, float, float, float] | None = None,
    limite_por_capa: int = 5000,
) -> dict[str, Any]:
    """Construye una FeatureCollection con una o varias capas."""
    features: list[dict[str, Any]] = []
    capas_incluidas: list[str] = []

    for capa in capas:
        columnas = ", ".join((f"{capa.id_columna} AS _id", *capa.propiedades))
        condiciones = ["geom IS NOT NULL"]
        params: dict[str, Any] = {
            "srid_salida": settings.srid_salida,
            "limite": limite_por_capa,
        }

        if bbox is not None:
            condiciones.append(
                "ST_Intersects("
                "geom, "
                "ST_Transform("
                "ST_MakeEnvelope(:minx, :miny, :maxx, :maxy, 4326), "
                ":srid_almacenamiento"
                ")"
                ")"
            )
            params.update(
                {
                    "minx": bbox[0],
                    "miny": bbox[1],
                    "maxx": bbox[2],
                    "maxy": bbox[3],
                    "srid_almacenamiento": settings.srid_almacenamiento,
                }
            )

        sql = text(
            f"SELECT {columnas}, "
            "ST_AsGeoJSON(ST_Force2D(ST_Transform(geom, :srid_salida)), 9) AS _geojson "
            f"FROM {capa.tabla} "
            f"WHERE {' AND '.join(condiciones)} "
            "LIMIT :limite"
        )

        filas = db.execute(sql, params).mappings().all()
        for fila in filas:
            geometria = fila["_geojson"]
            if geometria is None:
                continue
            propiedades = {propiedad: fila[propiedad] for propiedad in capa.propiedades}
            propiedades.update(
                {
                    "capa": capa.id,
                    "capa_nombre": capa.nombre,
                    "capa_grupo": capa.grupo,
                }
            )
            features.append(
                {
                    "type": "Feature",
                    "id": fila["_id"],
                    "geometry": json.loads(geometria),
                    "properties": propiedades,
                }
            )

        capas_incluidas.append(capa.id)

    return {
        "type": "FeatureCollection",
        "capas": capas_incluidas,
        "total_features": len(features),
        "features": features,
    }


def catalogo_capas(db: Session, capas: list[CapaDef]) -> dict[str, Any]:
    """Cuenta los registros con geometría de cada capa habilitada."""
    items: list[dict[str, Any]] = []
    total_registros = 0

    for capa in capas:
        registros = int(
            db.execute(
                text(f"SELECT count(*) FROM {capa.tabla} WHERE geom IS NOT NULL")
            ).scalar_one()
        )
        total_registros += registros
        items.append(
            {
                "id": capa.id,
                "nombre": capa.nombre,
                "descripcion": capa.descripcion,
                "grupo": capa.grupo,
                "tipo_geometria": capa.tipo_geometria,
                "propiedades": list(capa.propiedades),
                "demo": capa.demo,
                "registros": registros,
            }
        )

    return {
        "total_capas": len(items),
        "total_registros": total_registros,
        "capas": items,
    }
