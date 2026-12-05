# Geovisor Campus Universidad de Pamplona

Geovisor web interactivo para consultar espacialmente las edificaciones, los
salones y los horarios académicos del campus de la Universidad de Pamplona.

## Estado del proyecto

| Fase | Estado |
|---|---|
| Fase 1 - Repositorio y base de datos local | Completada |
| Fase 2 - Backend FastAPI + Alembic | Completada |
| Fase 3 - Frontend React | Pendiente |
| Fase 4 - Documento técnico y manual de usuario | En progreso |

## Stack tecnológico

- **Backend:** FastAPI, SQLAlchemy 2, Alembic, Pydantic, GeoAlchemy2.
- **Base de datos:** PostgreSQL 16 + PostGIS (almacenamiento en EPSG:9377).
- **Frontend:** React + TypeScript + Vite (Fase 3).
- **Mapas:** Leaflet / MapLibre GL / OpenLayers (por definir en Fase 3).

## Estructura del repositorio

```text
geovisor-unipamplona/
├── backend/                  # API FastAPI
│   ├── alembic/              # Migraciones
│   ├── app/                  # Código de la aplicación
│   ├── scripts/              # Verificación de la base de datos
│   ├── tests/                # Pruebas de integración
│   └── README.md             # Guía detallada del backend
├── database/                 # Dump real y guía de restauración
├── docs/                     # Documento técnico y manual de usuario
├── frontend/                 # Aplicación React (Fase 3)
└── README.md
```

## Requisitos

- PostgreSQL 16 con PostGIS 3.x.
- Python 3.12 o superior.
- Node.js 20 o superior (solo para la Fase 3).

## Puesta en marcha desde cero

### 1. Clonar el repositorio

```powershell
git clone https://github.com/SebastianMendoza12/geovisor-unipamplona.git
cd geovisor-unipamplona
```

### 2. Restaurar la base de datos

El archivo `database/campus_unipamplona.sql` es un dump **real** del campus.
Incluye la creación de la base, los esquemas `academico` y `cartografia`, la
extensión PostGIS y los datos. Restáurelo con `psql` (no con un editor SQL,
porque usa las instrucciones `\connect` y `\restrict`):

```powershell
$env:PGPASSWORD = "postgres"
& "C:\Program Files\PostgreSQL\16\bin\psql.exe" -U postgres -h localhost `
  -v ON_ERROR_STOP=1 -f .\database\campus_unipamplona.sql
```

Si la base `campus_unipamplona` ya existe, el `CREATE DATABASE` incluido en el
dump fallará. En ese caso puede ignorar ese error o restaurar sobre una
instancia limpia. Para más detalle consulte `database/README.md`.

### 3. Configurar y ejecutar el backend

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt

Copy-Item .env.example .env
# Edite DATABASE_URL en .env con su usuario y contraseña de PostgreSQL.

python scripts\verificar_bd.py
alembic upgrade head
alembic check
uvicorn app.main:app --reload --port 8000
```

Abrir:

- Swagger UI: <http://127.0.0.1:8000/docs>
- ReDoc: <http://127.0.0.1:8000/redoc>
- Salud del servicio: <http://127.0.0.1:8000/api/v1/salud>

En macOS o Linux los comandos equivalentes son:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
python scripts/verificar_bd.py
alembic upgrade head
alembic check
uvicorn app.main:app --reload --port 8000
```

### 4. Ejecutar las pruebas

```powershell
cd backend
pip install -r requirements-dev.txt
pytest -q
```

Resultado esperado: **25 pruebas aprobadas** contra la base de datos real. Si la
base no está disponible, las pruebas se omiten automáticamente.

## API principal

Todos los endpoints están bajo `/api/v1`.

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/v1/salud` | Estado del servicio, PostGIS y SRID. |
| GET | `/api/v1/geovisor/capas` | Capas del campus en GeoJSON (EPSG:4326). |
| GET | `/api/v1/geovisor/capas/catalogo` | Catálogo y conteo de capas. |
| GET | `/api/v1/geovisor/capas/{capa}` | Una capa específica. |
| GET | `/api/v1/espacios` | Espacios/salones con filtros. |
| GET | `/api/v1/horarios` | Horarios por salón, asignatura o docente. |

Ejemplos:

```powershell
Invoke-RestMethod "http://127.0.0.1:8000/api/v1/geovisor/capas?capas=salones"
Invoke-RestMethod "http://127.0.0.1:8000/api/v1/geovisor/capas/catalogo"
Invoke-RestMethod "http://127.0.0.1:8000/api/v1/espacios?codigo=MF107"
Invoke-RestMethod "http://127.0.0.1:8000/api/v1/horarios?espacio=MF107"
Invoke-RestMethod "http://127.0.0.1:8000/api/v1/horarios?asignatura=BASE%20DE%20DATOS"
```

La documentación completa del backend está en `backend/README.md`.

## Decisiones clave

- **Producción:** tablas `cartografia.*_real`. `cartografia.salones_real` es la
  tabla que se vincula con `academico.espacios_catalogo`.
- **Demo/legacy:** `bloques`, `espacios`, `puntos_interes`, `vias` y
  `limite_campus` se ocultan por defecto y solo se exponen con
  `?incluir_demo=true`. La vista `cartografia.v_resumen_bloques` resume esas
  tablas demo y no se consume en producción.
- **SRID:** almacenamiento en EPSG:9377 y entrega GeoJSON en EPSG:4326.
- **Alembic:** `include_schemas=True` y un filtro que solo rastrea las tablas
  modeladas de `academico` y `cartografia`. PostGIS, vistas, funciones,
  triggers y tablas demo quedan fuera de `autogenerate`.
- **Datos reales:** el dump se conserva tal cual. Las diferencias menores
  detectadas (por ejemplo `MF106-1` o el nombre de `MF106-2`) se documentan,
  pero no se corrigen automáticamente en la base.

## Flujo de ramas

- `main`: versión estable.
- `develop`: integración de desarrollo.
- `feat/api-espacios`: backend FastAPI/Alembic.
- `feat/mapa-react`: frontend React.
- `docs/documento-tecnico`: documento técnico y manual.

Los cambios se integran mediante Pull Request.

## Documentación

- Backend: `backend/README.md`
- Base de datos: `database/README.md`
- Documento técnico Fase 2: `docs/documento_tecnico/fase2_backend.md`
