"""Pruebas del endpoint de salud."""

from __future__ import annotations

from fastapi.testclient import TestClient


def test_salud_responde_ok(client: TestClient) -> None:
    respuesta = client.get("/api/v1/salud")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["estado"] == "ok"
    assert cuerpo["base_de_datos"] == "conectada"
    assert cuerpo["srid_almacenamiento"] == 9377
    assert cuerpo["srid_disponible"] is True
    assert cuerpo["srid_salida"] == 4326
    assert cuerpo["postgis"]


def test_raiz_documenta_endpoints(client: TestClient) -> None:
    respuesta = client.get("/")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["documentacion"] == "/docs"
    assert cuerpo["capas"] == "/api/v1/geovisor/capas"
