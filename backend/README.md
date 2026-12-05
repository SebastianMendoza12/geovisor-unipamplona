# Backend - Geovisor Campus Unipamplona

API REST construida con **FastAPI + SQLAlchemy 2 + Alembic + PostgreSQL/PostGIS**.
Entrega las capas del campus en GeoJSON (EPSG:4326), el catálogo de espacios y
los horarios académicos vinculados a la geometría de cada salón.

## Requisitos

- Python 3.12 o superior.
- PostgreSQL 16 con la extensión **PostGIS**.
- Base de datos `campus_unipamplona` restaurada desde
  `database/campus_unipamplona.sql` (ver `database/README.md`).

## Instalación desde cero

```powershell
cd backend

# 1. Entorno virtual
python -m venv .venv
.\.venv\Scripts\Activate.ps1

# 2. Dependencias
python -m pip install --upgrade pip
pip install -r requirements.txt

# 3. Configuración local
Copy-Item .env.example .env
# Edite DATABASE_URL en .env con su usuario/clave de PostgreSQL.

# 4. Verificar conexión, PostGIS, SRID 9377 y datos
python scripts\verificar_bd.py

# 5. Registrar la versión base de Alembic (no borra ni recrea tablas)
alembic upgrade head
alembic check

# 6. Ejecutar la API
uvicorn app.main:app --reload --port 8000
```

Abrir:

- Swagger UI: <http://127.0.0.1:8000/docs>
- ReDoc: <http://127.0.0.1:8000/redoc>
- OpenAPI JSON: <http://127.0.0.1:8000/openapi.json>
- Salud del servicio: <http://127.0.0.1:8000/api/v1/salud>

## Variables de entorno

El archivo `.env` no se sube al repositorio. Use `.env.example` como plantilla.

| Variable | Descripción | Valor por defecto |
|---|---|---|
| `DATABASE_URL` | Cadena de conexión PostgreSQL | `postgresql+psycopg://postgres:postgres@localhost:5432/campus_unipamplona` |
| `CORS_ORIGINS` | Orígenes permitidos, separados por coma | `http://localhost:5173,http://127.0.0.1:5173` |
| `API_V1_PREFIX` | Prefijo de la API | `/api/v1` |
| `SRID_ALMACENAMIENTO` | SRID de las geometrías en PostGIS | `9377` |
| `SRID_SALIDA` | SRID de las geometrías GeoJSON | `4326` |
| `EXPONER_CAPAS_DEMO` | Incluye capas demo por defecto | `false` |

Se aceptan URLs `postgres://...` y `postgresql://...`; el backend las adapta
automáticamente a `postgresql+psycopg://...` (psycopg 3).

## Estructura

```text
backend/
├── alembic/                  # Entorno y migraciones
├── app/
│   ├── api/v1/endpoints/     # Endpoints HTTP
│   ├── core/config.py        # Variables de entorno
│   ├── db/                   # Motor, sesión y Base declarativa
│   ├── models/               # Modelos ORM de referencia
│   ├── schemas/              # Contratos Pydantic de respuesta
│   ├── services/             # Consultas SQL y transformación GeoJSON
│   └── main.py               # Aplicación FastAPI
├── scripts/verificar_bd.py   # Diagnóstico de la base
├── tests/                    # Pruebas de integración
├── alembic.ini
├── requirements.txt
└── .env.example
```

Los endpoints usan SQL explícito parametrizado en `app/services/`. Los modelos
ORM existen para que Alembic conozca las tablas que administra y pueda comparar
cambios futuros; no se usan para hidratar objetos en las respuestas.

## Capas disponibles

| ID | Nombre | Tabla | Geometría |
|---|---|---|---|
| `campus` | Campus | `cartografia.campus_real` | Polygon |
| `edificios` | Edificios | `cartografia.edificios_real` | MultiPolygon |
| `salones` | Salones | `cartografia.salones_real` | Polygon |
| `senderos` | Senderos | `cartografia.senderos_real` | LineString |
| `vias` | Vías | `cartografia.vias_real` | LineString |
| `puntos_interes` | Puntos de interés | `cartografia.puntosint_real` | Point |
| `zonas_verdes` | Zonas verdes | `cartografia.zonasverdes_real` | MultiPolygon |
| `deportes` | Escenarios deportivos | `cartografia.deportes_real` | MultiPolygon |

Capas demo/legacy (solo con `incluir_demo=true`): `bloques`, `espacios_demo`,
`puntos_interes_demo`, `vias_demo` y `limite_campus`.

## Endpoints

### `GET /api/v1/salud`

Comprueba conexión, versión de PostGIS y disponibilidad del SRID 9377.

```json
{
  "estado": "ok",
  "aplicacion": "Geovisor Campus Unipamplona",
  "base_de_datos": "conectada",
  "postgis": "3.6 USE_GEOS=1 USE_PROJ=1 USE_STATS=1",
  "srid_almacenamiento": 9377,
  "srid_disponible": true,
  "srid_salida": 4326
}
```

### `GET /api/v1/geovisor/capas`

Devuelve una `FeatureCollection` GeoJSON con todas las capas habilitadas,
transformadas de EPSG:9377 a EPSG:4326.

Parámetros:

- `capas`: lista separada por comas (`campus,salones,vias`).
- `bbox`: `minx,miny,maxx,maxy` en EPSG:4326.
- `limite`: máximo de registros por capa (1–20000, por defecto 5000).
- `incluir_demo`: incluye capas demo/legacy.

Ejemplo:

```powershell
Invoke-RestMethod "http://127.0.0.1:8000/api/v1/geovisor/capas?capas=salones&limite=10"
```

Cada feature incluye en `properties`:

```json
{
  "capa": "salones",
  "capa_nombre": "Salones",
  "capa_grupo": "Infraestructura",
  "nomenclatu": "MF107",
  "nombre": "MF107",
  "bloque": "MF",
  "edificio": "MARCO FIDEL SUAREZ",
  "piso": 1,
  "tipo": "AULA INFORMATICA",
  "capacidad": 18,
  "area_m2": 41.435075
}
```

### `GET /api/v1/geovisor/capas/catalogo`

Lista las capas habilitadas, su grupo, tipo de geometría y número de registros.

### `GET /api/v1/geovisor/capas/{capa}`

Devuelve una sola capa. Ejemplo: `/api/v1/geovisor/capas/salones`.

### `GET /api/v1/espacios`

Lista el catálogo académico enriquecido con la geometría de
`cartografia.salones_real`.

Parámetros:

- `bloque`: bloque, por ejemplo `MF`.
- `edificio`: nombre del edificio (búsqueda parcial).
- `tipo`: tipo de espacio o recurso (`aula`, `laboratorio`, etc.).
- `codigo`: nomenclatura o código del salón (`MF107`).
- `q`: búsqueda general.
- `periodo`: periodo académico (`2026-2`).
- `limite` / `desplazamiento`: paginación.

Ejemplo:

```powershell
Invoke-RestMethod "http://127.0.0.1:8000/api/v1/espacios?codigo=MF107"
```

Respuesta:

```json
{
  "total": 1,
  "items": [
    {
      "id": 1,
      "nomenclatura": "MF107",
      "edificio": "Edificio Marco Fidel Suarez",
      "tipo_recurso": "Aula informatica",
      "capacidad": 18,
      "periodo": "2026-2",
      "cartografia_espacio_id": 2,
      "bloque": "MF",
      "edificio_cartografia": "MARCO FIDEL SUAREZ",
      "piso": 1,
      "tipo_cartografia": "AULA INFORMATICA",
      "area_m2": 41.435075,
      "total_horarios": 54,
      "geometria": {"type": "Polygon", "coordinates": []},
      "centro": {"type": "Point", "coordinates": []}
    }
  ]
}
```

### `GET /api/v1/horarios`

Consulta `academico.v_horarios_detalle` y vincula cada franja con el polígono
del salón en `cartografia.salones_real`. Si no se envía periodo, se usa el más
reciente registrado.

Parámetros:

- `espacio`: nomenclatura o código del salón (búsqueda parcial).
- `asignatura`: nombre o código de la asignatura (búsqueda parcial).
- `docente`: nombre del docente (búsqueda parcial).
- `dia`: día de la semana; acepta mayúsculas y tildes (`Miércoles`).
- `grupo`: grupo o sección.
- `periodo`: periodo académico.
- `limite` / `desplazamiento`: paginación.

Ejemplos:

```powershell
Invoke-RestMethod "http://127.0.0.1:8000/api/v1/horarios?espacio=MF107"
Invoke-RestMethod "http://127.0.0.1:8000/api/v1/horarios?asignatura=BASE%20DE%20DATOS"
Invoke-RestMethod "http://127.0.0.1:8000/api/v1/horarios?docente=FABIO%20RAFAEL%20TRIANA"
```

Respuesta con horarios:

```json
{
  "total": 54,
  "periodo": "2026-2",
  "periodos_disponibles": ["2026-2"],
  "espacio_encontrado": true,
  "mensaje": null,
  "items": [
    {
      "espacio": "MF107",
      "edificio": "Edificio Marco Fidel Suarez",
      "tipo_recurso": "Aula informatica",
      "capacidad": 18,
      "codigo_asignatura": null,
      "asignatura": "BASE DE DATOS I",
      "docente": "JUAN ALEJANDRO CARRILLO JAIMES",
      "dia": "Viernes",
      "hora_inicio": "06:00:00",
      "hora_fin": "07:00:00",
      "grupo": "B",
      "periodo": "2026-2",
      "cartografia_espacio_id": 2,
      "bloque": "MF",
      "piso": 1,
      "geometria": {"type": "Polygon", "coordinates": []},
      "centro": {"type": "Point", "coordinates": []}
    }
  ]
}
```

Respuesta vacía (salón sin horarios en el periodo):

```json
{
  "total": 0,
  "periodo": "2026-2",
  "periodos_disponibles": ["2026-2"],
  "espacio_encontrado": true,
  "mensaje": "El espacio 'MF109' no tiene horarios registrados en el periodo 2026-2.",
  "items": []
}
```

## Decisión sobre las fuentes de datos

### Producción: tablas `*_real`

| Capa | Tabla | Registros |
|---|---|---:|
| Campus | `cartografia.campus_real` | 1 |
| Edificios | `cartografia.edificios_real` | 25 |
| Salones | `cartografia.salones_real` | 7 |
| Senderos | `cartografia.senderos_real` | 13 |
| Vías | `cartografia.vias_real` | 4 |
| Puntos de interés | `cartografia.puntosint_real` | 17 |
| Zonas verdes | `cartografia.zonasverdes_real` | 1 |
| Escenarios deportivos | `cartografia.deportes_real` | 7 |

Razones:

1. Contienen el levantamiento real del campus.
2. `cartografia.salones_real` es la tabla referenciada por
   `academico.espacios_catalogo.cartografia_espacio_id`; por tanto, es la única
   que permite vincular horarios con polígonos de salones.
3. Las tablas sin sufijo contienen datos sintéticos de prueba (por ejemplo,
   `bloques` tiene 2 registros genéricos y `espacios` tiene 3 aulas de ejemplo).

### Demo/legacy

Las tablas `cartografia.bloques`, `espacios`, `puntos_interes`, `vias` y
`limite_campus` no se consumen por defecto. Se exponen únicamente con
`?incluir_demo=true` para comparación o pruebas. La vista
`cartografia.v_resumen_bloques` resume esas tablas demo y tampoco se consume en
producción.

### Calidad de datos

El dump se conserva **tal cual** porque corresponde a información real del
campus. El backend no aplica saneamiento automático. Se documentan las
diferencias menores detectadas:

- `cartografia.salones_real` puede tener `nombre` distinto de `nomenclatu`.
  El backend usa `nomenclatu` para identificar el salón y no depende de que
  ambos campos coincidan.
- `academico.espacios_catalogo` incluye la observación de `MF106-1` y el tipo
  `AULA INFORMATICA` en mayúsculas. Los filtros usan `ILIKE`, por lo que no
  afectan la consulta.
- `academico.asignaturas.codigo` está vacío en los datos actuales; por eso la
  búsqueda por asignatura se apoya principalmente en el nombre.

## Alembic

```powershell
alembic current        # versión aplicada
alembic upgrade head   # aplica migraciones pendientes
alembic check          # verifica que los modelos coincidan con la base
alembic revision --autogenerate -m "descripcion"
alembic upgrade head
```

Reglas de `alembic/env.py`:

- `include_schemas=True`.
- Solo se rastrean las tablas declaradas en `app/models` dentro de `academico`
  y `cartografia`.
- PostGIS, `spatial_ref_sys`, `public`, vistas, funciones, triggers y tablas
  demo quedan fuera de `autogenerate`.
- La migración `0001_baseline` es idempotente: crea la extensión y los esquemas
  solo si no existen. No elimina datos en `downgrade`.

En este repositorio `alembic check` responde **“No new upgrade operations
detected.”** contra la base restaurada.

## Pruebas

```powershell
pip install -r requirements-dev.txt
pytest -q
```

Cobertura actual: **25 pruebas** de integración contra la base real.

Casos incluidos:

- Salud, PostGIS y SRID 9377.
- FeatureCollection, capas reales, capa demo oculta/visible, catálogo y bbox.
- Verificación de coordenadas en EPSG:4326.
- Espacios por código, bloque, tipo, periodo, paginación y búsqueda vacía.
- Horarios por espacio, asignatura, docente, día con tilde y filtros combinados.
- Salón sin horarios (`MF109`) y espacio inexistente.

Si PostgreSQL no está disponible, las pruebas se omiten automáticamente con un
mensaje claro.

## Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| `connection refused` | PostgreSQL no está iniciado | Inicie el servicio de PostgreSQL 16. |
| `password authentication failed` | Credenciales incorrectas | Ajuste `DATABASE_URL` en `backend/.env`. |
| `type "geometry" does not exist` | PostGIS no está habilitado | Ejecute `CREATE EXTENSION postgis;` en la base. |
| `SRID 9377 no existe` | `spatial_ref_sys` incompleto | Restaure el dump completo o instale el SRID. |
| `alembic check` reporta diferencias | Modelos desactualizados | Revise la migración antes de aplicarla. |
| Error de locale al restaurar el dump | El dump pide `es_CO.UTF-8` | Cree la base manualmente con `createdb` y restaure con `psql -d`. |
| CORS bloquea el frontend | Origen no autorizado | Agregue la URL a `CORS_ORIGINS`. |
