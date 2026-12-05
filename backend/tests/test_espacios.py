"""Pruebas del endpoint de espacios."""

from __future__ import annotations

from typing import Any

from fastapi.testclient import TestClient


def _primer_punto(coordenadas: Any) -> list[float]:
    if isinstance(coordenadas[0], (int, float)):
        return coordenadas
    return _primer_punto(coordenadas[0])


def test_lista_espacios(client: TestClient) -> None:
    respuesta = client.get("/api/v1/espacios")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] >= 7
    assert len(cuerpo["items"]) >= 1

    item = cuerpo["items"][0]
    assert item["nomenclatura"]
    assert item["geometria"] is not None
    assert item["centro"] is not None
    assert item["total_horarios"] >= 0


def test_filtro_por_codigo_mf107(client: TestClient) -> None:
    respuesta = client.get("/api/v1/espacios?codigo=MF107")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] == 1
    assert cuerpo["items"][0]["nomenclatura"] == "MF107"
    lon, lat = _primer_punto(cuerpo["items"][0]["geometria"]["coordinates"])
    assert -180 <= lon <= 180
    assert -90 <= lat <= 90


def test_filtro_por_tipo_laboratorio(client: TestClient) -> None:
    respuesta = client.get("/api/v1/espacios?tipo=laboratorio")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] >= 1
    assert any("MF111" in item["nomenclatura"] for item in cuerpo["items"])


def test_filtro_por_bloque(client: TestClient) -> None:
    respuesta = client.get("/api/v1/espacios?bloque=MF")

    assert respuesta.status_code == 200
    assert respuesta.json()["total"] >= 7


def test_filtro_por_periodo(client: TestClient) -> None:
    respuesta = client.get("/api/v1/espacios?periodo=2026-2")

    assert respuesta.status_code == 200
    assert respuesta.json()["total"] >= 7


def test_busqueda_sin_resultados(client: TestClient) -> None:
    respuesta = client.get("/api/v1/espacios?codigo=NO-EXISTE")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] == 0
    assert cuerpo["items"] == []


def test_paginacion(client: TestClient) -> None:
    respuesta = client.get("/api/v1/espacios?limite=2&desplazamiento=0")

    assert respuesta.status_code == 200
    assert len(respuesta.json()["items"]) == 2
