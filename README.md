# Geovisor Campus Universidad de Pamplona

Geovisor web interactivo para consultar espacialmente las edificaciones, los
salones y los horarios académicos del campus de la Universidad de Pamplona.

## Tabla de contenido

1. [Características](#características)
2. [Stack tecnológico](#stack-tecnológico)
3. [Estructura del repositorio](#estructura-del-repositorio)
4. [Requisitos](#requisitos)
5. [Puesta en marcha desde cero](#puesta-en-marcha-desde-cero)
6. [Uso del geovisor](#uso-del-geovisor)
7. [API principal](#api-principal)
8. [Decisiones clave](#decisiones-clave)
9. [Solución de problemas](#solución-de-problemas)
10. [Flujo de ramas](#flujo-de-ramas)
11. [Documentación](#documentación)

## Características

- Mapa interactivo del campus con capas GeoJSON servidas por la API.
- Panel de capas para activar y desactivar edificios, salones, senderos, vías,
  puntos de interés, zonas verdes y escenarios deportivos.
- Búsqueda de salones por código, bloque o edificio, y búsqueda de horarios por
  asignatura, docente o día.
- Panel de detalle con los datos del espacio y su horario semanal (día, franja,
  asignatura, docente y grupo), con selector de periodo.
- Indicadores de carga, mensajes claros para resultados vacíos o errores, y
  diseño responsive para escritorio y móvil.

## Stack tecnológico

- **Backend:** FastAPI, SQLAlchemy 2, Alembic, Pydantic, GeoAlchemy2.
- **Base de datos:** PostgreSQL 16 + PostGIS (almacenamiento en EPSG:9377).
- **Frontend:** React 19 + TypeScript + Vite, Leaflet / React-Leaflet y Axios.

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
├── frontend/                 # Aplicación React + Leaflet
│   └── src/
│       ├── api/              # Cliente HTTP (Axios)
│       ├── components/       # Mapa, paneles, detalle y horario semanal
│       ├── lib/              # Utilidades geográficas y de capas
│       └── pages/            # Página principal del geovisor
└── README.md
```

## Requisitos

- PostgreSQL 16 con PostGIS 3.x.
- Python 3.12 o superior.
- Node.js 20 o superior.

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

En macOS o Linux:

```bash
PGPASSWORD=postgres psql -U postgres -h localhost \
  -v ON_ERROR_STOP=1 -f database/campus_unipamplona.sql
```

Si la base `campus_unipamplona` ya existe, el `CREATE DATABASE` incluido en el
dump fallará. En ese caso puede ignorar ese error o restaurar sobre una
instancia limpia. Más detalle en `database/README.md`.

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

En macOS o Linux:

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

Abrir:

- Swagger UI: <http://127.0.0.1:8000/docs>
- ReDoc: <http://127.0.0.1:8000/redoc>
- Salud del servicio: <http://127.0.0.1:8000/api/v1/salud>

### 4. Configurar y ejecutar el frontend

Con el backend corriendo, abra otra terminal:

```powershell
cd frontend
npm install
Copy-Item .env.example .env
npm run dev
```

En macOS o Linux use `cp .env.example .env` en lugar de `Copy-Item`.

El archivo `frontend/.env` define la URL de la API:

```env
VITE_API_URL=http://127.0.0.1:8000/api/v1
```

Abrir el geovisor en <http://localhost:5173>.

Comandos útiles del frontend:

| Comando | Descripción |
|---|---|
| `npm run dev` | Servidor de desarrollo con recarga en caliente. |
| `npm run build` | Verificación de tipos y compilación de producción en `dist/`. |
| `npm run preview` | Sirve localmente la compilación de producción. |
| `npm run lint` | Análisis estático con oxlint. |

### 5. Ejecutar las pruebas del backend

```powershell
cd backend
pip install -r requirements-dev.txt
pytest -q
```

Resultado esperado: **25 pruebas aprobadas** contra la base de datos real. Si la
base no está disponible, las pruebas se omiten automáticamente.

## Uso del geovisor

1. Abra <http://localhost:5173>. El encabezado indica si la API está disponible.
2. Navegue el mapa con arrastre y zoom.
3. En el panel **Capas** active o desactive las capas del campus.
4. En el panel **Espacios** busque un salón por código (por ejemplo `MF107`) y
   selecciónelo para centrar el mapa sobre él.
5. En el panel **Horarios** busque por asignatura, docente o día.
6. Haga clic en un edificio o salón del mapa para abrir el panel de detalle con
   sus datos y su horario semanal. Si el salón no tiene horarios en el periodo
   consultado, se muestra un mensaje informativo.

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

## Solución de problemas

| Problema | Causa probable | Solución |
|---|---|---|
| El mapa carga vacío o el encabezado indica API no disponible | Backend apagado o `VITE_API_URL` incorrecta | Verifique que Uvicorn corra en el puerto 8000 y que `frontend/.env` apunte a `http://127.0.0.1:8000/api/v1`. Reinicie `npm run dev` tras editar `.env`. |
| Error de CORS en la consola del navegador | El origen del frontend no está permitido | Agregue el origen a `CORS_ORIGINS` en `backend/.env` y reinicie el backend. |
| `extension "postgis" does not exist` | PostGIS no está instalado | Instale PostGIS 3.x para PostgreSQL 16 y vuelva a restaurar el dump. |
| Error de conexión a la base de datos | Credenciales erróneas | Revise `DATABASE_URL` en `backend/.env`. |
| Un salón no muestra horarios | No tiene franjas cargadas en el periodo | Comportamiento esperado; pruebe otro periodo en el selector. |
| Falla `CREATE DATABASE` al restaurar | La base ya existe o falta el locale `es_CO.UTF-8` | Siga la opción B de `database/README.md`. |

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
- Documento técnico (Fase 2): `docs/documento_tecnico/fase2_backend.md`