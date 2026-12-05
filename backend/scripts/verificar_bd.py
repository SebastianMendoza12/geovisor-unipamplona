"""Verificación rápida de la base de datos del geovisor.

Uso:
    cd backend
    .\\.venv\\Scripts\\Activate.ps1
    python scripts/verificar_bd.py

Comprueba conexión, PostGIS, SRID 9377, esquemas, vistas y conteos de las
tablas reales. No modifica ningún dato.
"""

from __future__ import annotations

import sys
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parents[1]
if str(BASE_DIR) not in sys.path:
    sys.path.insert(0, str(BASE_DIR))

from sqlalchemy import text  # noqa: E402

from app.core.config import get_settings  # noqa: E402
from app.db.session import engine  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

settings = get_settings()

TABLAS_REALES = (
    "cartografia.campus_real",
    "cartografia.edificios_real",
    "cartografia.salones_real",
    "cartografia.senderos_real",
    "cartografia.vias_real",
    "cartografia.puntosint_real",
    "cartografia.zonasverdes_real",
    "cartografia.deportes_real",
)

TABLAS_ACADEMICAS = (
    "academico.asignaturas",
    "academico.docentes",
    "academico.espacios_catalogo",
    "academico.horarios",
)


def _ok(etiqueta: str, valor: object) -> None:
    print(f"[OK]   {etiqueta}: {valor}")


def _error(etiqueta: str, valor: object) -> None:
    print(f"[ERROR] {etiqueta}: {valor}")


def main() -> int:
    fallos = 0

    try:
        with engine.connect() as conexion:
            version = conexion.execute(text("SELECT version()")).scalar_one()
            base = conexion.execute(text("SELECT current_database()")).scalar_one()
            _ok("Conexión", f"{base} ({str(version).split(',')[0]})")

            postgis = conexion.execute(text("SELECT PostGIS_Version()")).scalar_one()
            _ok("PostGIS", postgis)

            srid = conexion.execute(
                text("SELECT EXISTS (SELECT 1 FROM spatial_ref_sys WHERE srid = :srid)"),
                {"srid": settings.srid_almacenamiento},
            ).scalar_one()
            if srid:
                _ok("SRID de almacenamiento", settings.srid_almacenamiento)
            else:
                fallos += 1
                _error("SRID de almacenamiento", f"{settings.srid_almacenamiento} no existe")

            for esquema in ("academico", "cartografia"):
                existe = conexion.execute(
                    text(
                        "SELECT EXISTS ("
                        "SELECT 1 FROM information_schema.schemata "
                        "WHERE schema_name = :esquema"
                        ")"
                    ),
                    {"esquema": esquema},
                ).scalar_one()
                if existe:
                    _ok("Esquema", esquema)
                else:
                    fallos += 1
                    _error("Esquema", f"{esquema} no existe")

            vista = conexion.execute(
                text("SELECT to_regclass('academico.v_horarios_detalle')")
            ).scalar_one()
            if vista:
                _ok("Vista", "academico.v_horarios_detalle")
            else:
                fallos += 1
                _error("Vista", "academico.v_horarios_detalle no existe")

            print("\nConteo de registros")
            for tabla in (*TABLAS_REALES, *TABLAS_ACADEMICAS):
                try:
                    total = conexion.execute(text(f"SELECT count(*) FROM {tabla}")).scalar_one()
                    _ok(tabla, total)
                except Exception as exc:  # pragma: no cover - depende del entorno
                    fallos += 1
                    _error(tabla, exc)

            periodos = conexion.execute(
                text("SELECT DISTINCT periodo FROM academico.horarios ORDER BY periodo")
            ).scalars().all()
            _ok("Periodos con horarios", ", ".join(periodos) if periodos else "(ninguno)")

    except Exception as exc:
        print(f"[ERROR] No fue posible conectar con la base de datos: {exc}")
        return 1

    print()
    if fallos:
        print(f"Verificación finalizada con {fallos} problema(s).")
        return 1
    print("Verificación completada correctamente.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
