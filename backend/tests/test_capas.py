"""Pruebas de las capas geográficas y del catálogo."""

from __future__ import annotations

from typing import Any

from fastapi.testclient import TestClient


def _primer_punto(coordenadas: Any) -> list[float]:
    """Extrae el primer par [lon, lat] de cualquier geometría GeoJSON."""
    if isinstance(coordenadas[0], (int, float)):
        return coordenadas
    return _primer_punto(coordenadas[0])


def test_capas_devuelve_feature_collection(client: TestClient) -> None:
    respuesta = client.get("/api/v1/geovisor/capas")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["type"] == "FeatureCollection"
    assert cuerpo["total_features"] > 0

    capas = set(cuerpo["capas"])
    assert {
        "campus",
        "edificios",
        "salones",
        "senderos",
        "vias",
        "puntos_interes",
        "zonas_verdes",
        "deportes",
    } <= capas
    # Las capas demo/legacy no se exponen por defecto.
    assert "bloques" not in capas


def test_capas_geometrias_estan_en_epsg_4326(client: TestClient) -> None:
    respuesta = client.get("/api/v1/geovisor/capas?capas=salones&limite=1")

    assert respuesta.status_code == 200
    feature = respuesta.json()["features"][0]
    lon, lat = _primer_punto(feature["geometry"]["coordinates"])

    assert -180 <= lon <= 180
    assert -90 <= lat <= 90
    assert feature["properties"]["capa"] == "salones"
    assert "nomenclatu" in feature["properties"]


def test_capa_individual_y_limite(client: TestClient) -> None:
    respuesta = client.get("/api/v1/geovisor/capas/salones?limite=2")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["capas"] == ["salones"]
    assert len(cuerpo["features"]) <= 2


def test_capa_inexistente_devuelve_404(client: TestClient) -> None:
    respuesta = client.get("/api/v1/geovisor/capas/no_existe")

    assert respuesta.status_code == 404
    assert "no encontrada" in respuesta.json()["detail"].lower()


def test_capa_demo_oculta_y_visible_con_flag(client: TestClient) -> None:
    oculta = client.get("/api/v1/geovisor/capas/bloques")
    assert oculta.status_code == 404
    assert "demo" in oculta.json()["detail"].lower()

    visible = client.get("/api/v1/geovisor/capas/bloques?incluir_demo=true")
    assert visible.status_code == 200
    assert visible.json()["capas"] == ["bloques"]


def test_catalogo_capas(client: TestClient) -> None:
    respuesta = client.get("/api/v1/geovisor/capas/catalogo")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total_capas"] >= 6
    assert cuerpo["total_registros"] > 0
    ids = {capa["id"] for capa in cuerpo["capas"]}
    assert "salones" in ids
    assert "bloques" not in ids


def test_bbox_filtra_capas(client: TestClient) -> None:
    base = client.get("/api/v1/geovisor/capas/salones?limite=1").json()
    lon, lat = _primer_punto(base["features"][0]["geometry"]["coordinates"])
    bbox = f"{lon - 0.0005},{lat - 0.0005},{lon + 0.0005},{lat + 0.0005}"

    respuesta = client.get(f"/api/v1/geovisor/capas/salones?bbox={bbox}")
    assert respuesta.status_code == 200
    assert respuesta.json()["total_features"] >= 1


def test_bbox_invalido_devuelve_422(client: TestClient) -> None:
    respuesta = client.get("/api/v1/geovisor/capas?bbox=1,2,3")

    assert respuesta.status_code == 422
    assert "bbox" in respuesta.json()["detail"].lower()
