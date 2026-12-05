"""Pruebas del endpoint de horarios."""

from __future__ import annotations

from fastapi.testclient import TestClient


def test_horarios_por_espacio(client: TestClient) -> None:
    respuesta = client.get("/api/v1/horarios?espacio=MF107")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] > 0
    assert cuerpo["periodo"] == "2026-2"
    assert cuerpo["mensaje"] is None
    assert all(item["espacio"] == "MF107" for item in cuerpo["items"])
    assert any(item["geometria"] is not None for item in cuerpo["items"])
    assert "2026-2" in cuerpo["periodos_disponibles"]


def test_horarios_por_asignatura(client: TestClient) -> None:
    respuesta = client.get("/api/v1/horarios?asignatura=BASE DE DATOS")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] > 0
    assert all("BASE DE DATOS" in item["asignatura"].upper() for item in cuerpo["items"])


def test_horarios_por_docente(client: TestClient) -> None:
    respuesta = client.get("/api/v1/horarios?docente=FABIO RAFAEL TRIANA")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] > 0
    assert all("FABIO RAFAEL TRIANA" in item["docente"].upper() for item in cuerpo["items"])


def test_horarios_por_dia_con_tilde(client: TestClient) -> None:
    respuesta = client.get("/api/v1/horarios?dia=Miércoles")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] > 0
    assert all(item["dia"] == "Miercoles" for item in cuerpo["items"])


def test_dia_invalido_devuelve_422(client: TestClient) -> None:
    respuesta = client.get("/api/v1/horarios?dia=Feriado")

    assert respuesta.status_code == 422
    assert "inválido" in respuesta.json()["detail"].lower()


def test_espacio_sin_horarios(client: TestClient) -> None:
    respuesta = client.get("/api/v1/horarios?espacio=MF109")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] == 0
    assert cuerpo["items"] == []
    assert cuerpo["espacio_encontrado"] is True
    assert "no tiene horarios" in cuerpo["mensaje"].lower()


def test_espacio_inexistente(client: TestClient) -> None:
    respuesta = client.get("/api/v1/horarios?espacio=NO-EXISTE")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] == 0
    assert cuerpo["espacio_encontrado"] is False
    assert "no existe" in cuerpo["mensaje"].lower()


def test_filtros_combinados(client: TestClient) -> None:
    respuesta = client.get("/api/v1/horarios?espacio=MF107&dia=Lunes&periodo=2026-2")

    assert respuesta.status_code == 200
    cuerpo = respuesta.json()
    assert cuerpo["total"] >= 1
    assert all(item["espacio"] == "MF107" for item in cuerpo["items"])
    assert all(item["dia"] == "Lunes" for item in cuerpo["items"])
    assert all(item["periodo"] == "2026-2" for item in cuerpo["items"])
