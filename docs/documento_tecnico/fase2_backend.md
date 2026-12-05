# Documento técnico - Fase 2: Backend FastAPI y Alembic

**Proyecto:** Geovisor Campus Universidad de Pamplona  
**Rama de trabajo:** `feat/api-espacios`  
**Fecha de avance:** 2026-12-05  
**Base de datos:** `campus_unipamplona` (PostgreSQL 16 + PostGIS 3.6)  
**Estado:** Fase 2 completada

---

## 1. Resumen ejecutivo

La Fase 2 construye la API que alimenta el geovisor web. El backend entrega las
capas cartográficas del campus en GeoJSON (EPSG:4326), el catálogo de espacios
con filtros y los horarios académicos vinculados al polígono de cada salón.

La implementación usa FastAPI, SQLAlchemy 2, Alembic y psycopg 3 sobre la base
real `campus_unipamplona`. El esquema físico se restauró desde el dump y no se
aplicó saneamiento: los datos se conservan tal como fueron levantados. Alembic
se integró de forma no destructiva para versionar únicamente las tablas del
dominio (`academico` y `cartografia`), dejando fuera PostGIS, vistas, funciones
y tablas demo.

Resultado verificado:

- 25 pruebas de integración aprobadas.
- `alembic check` sin diferencias: `No new upgrade operations detected`.
- Endpoints probados contra 1 campus, 25 edificios, 7 salones, 13 senderos,
  4 vías, 17 puntos de interés, 1 zona verde, 7 escenarios deportivos,
  7 espacios académicos y 218 franjas horarias.

---

## 2. Objetivo y alcance

### 2.1 Objetivo

Construir una API REST que permita al frontend:

1. Renderizar el campus y sus capas geográficas.
2. Buscar salones y espacios por bloque, edificio, tipo o código.
3. Consultar la disponibilidad horaria de un salón o de una asignatura.
4. Relacionar cada horario con el polígono del salón para centrar el mapa.

### 2.2 Alcance de la fase

Incluido:

- Entorno Python y dependencias.
- Configuración por `.env`.
- Sesión SQLAlchemy y modelos de referencia.
- Integración de Alembic con `include_schemas=True`.
- Endpoints de salud, capas, espacios y horarios.
- Transformación EPSG:9377 → EPSG:4326.
- Pruebas de integración y script de verificación de la base.
- Documentación técnica.

Fuera de alcance:

- Autenticación y autorización.
- Edición de datos desde la API.
- Frontend React (Fase 3).
- Manual de usuario con capturas (Fase 4).
- Saneamiento o corrección de los datos reales.

---

## 3. Arquitectura

```text
React (Fase 3)
     │  HTTP / JSON
     ▼
FastAPI (app/main.py)
     │
     ├── /api/v1/salud
     ├── /api/v1/geovisor/capas
     ├── /api/v1/espacios
     └── /api/v1/horarios
     │
     ▼
SQLAlchemy 2 + psycopg 3
     │
     ▼
PostgreSQL 16 + PostGIS
  ├── academico
  └── cartografia
```

Componentes:

- `app/core/config.py`: lectura de `.env` con `pydantic-settings`.
- `app/db/session.py`: motor y sesión de SQLAlchemy.
- `app/models/`: modelos ORM de referencia para Alembic.
- `app/schemas/`: contratos de respuesta con Pydantic.
- `app/services/`: SQL parametrizado y construcción de GeoJSON.
- `app/api/v1/endpoints/`: endpoints HTTP.
- `alembic/`: versionamiento del esquema.

Los endpoints usan SQL explícito en lugar del ORM para controlar las funciones
PostGIS (`ST_Transform`, `ST_AsGeoJSON`, `ST_PointOnSurface`, `ST_Intersects`)
y mantener las consultas legibles. Los modelos ORM existen para que Alembic
conozca las tablas administradas.

---

## 4. Estructura del backend

```text
backend/
├── alembic/
│   ├── env.py
│   ├── script.py.mako
│   └── versions/0001_baseline.py
├── app/
│   ├── api/
│   │   ├── deps.py
│   │   └── v1/
│   │       ├── router.py
│   │       └── endpoints/
│   │           ├── salud.py
│   │           ├── geovisor.py
│   │           ├── espacios.py
│   │           └── horarios.py
│   ├── core/config.py
│   ├── db/
│   │   ├── base.py
│   │   └── session.py
│   ├── models/
│   │   ├── academico.py
│   │   └── cartografia.py
│   ├── schemas/
│   │   ├── capas.py
│   │   ├── espacios.py
│   │   └── horarios.py
│   ├── services/
│   │   ├── capas.py
│   │   ├── espacios.py
│   │   └── horarios.py
│   └── main.py
├── scripts/verificar_bd.py
├── tests/
├── alembic.ini
├── requirements.txt
├── requirements-dev.txt
└── .env.example
```

---

## 5. Configuración y seguridad

La configuración se lee de `backend/.env`, ignorado por Git. La plantilla
`backend/.env.example` documenta las variables:

| Variable | Uso |
|---|---|
| `DATABASE_URL` | Conexión PostgreSQL; se normaliza a psycopg 3. |
| `CORS_ORIGINS` | Orígenes permitidos para el frontend. |
| `API_V1_PREFIX` | Prefijo de la API (`/api/v1`). |
| `SRID_ALMACENAMIENTO` | SRID de las geometrías en PostGIS (`9377`). |
| `SRID_SALIDA` | SRID de entrega GeoJSON (`4326`). |
| `EXPONER_CAPAS_DEMO` | Expone capas demo por defecto (`false`). |

Decisiones:

- No se versionan credenciales.
- `.env.example` no contiene contraseñas reales.
- CORS queda restringido a los orígenes del frontend de Vite.
- La conexión usa `pool_pre_ping=True` para tolerar reconexiones.

---

## 6. Base de datos

### 6.1 Esquemas

| Esquema | Contenido |
|---|---|
| `academico` | Asignaturas, docentes, espacios y horarios. |
| `cartografia` | Capas geográficas reales y tablas demo/legacy. |
| `public` | Extensión PostGIS, `spatial_ref_sys` y `alembic_version`. |

### 6.2 Fuentes de producción y demo

Se revisó `cartografia.v_resumen_bloques` y las tablas `*_real` frente a las
tablas de prueba. Conclusión:

**Producción:** `campus_real`, `edificios_real`, `salones_real`,
`senderos_real`, `vias_real`, `puntosint_real`, `zonasverdes_real`,
`deportes_real`.

Razones:

1. Son el levantamiento real del campus.
2. `salones_real` es la tabla referenciada por
   `academico.espacios_catalogo.cartografia_espacio_id`; sin ella no se puede
   vincular un horario con su polígono.
3. Las tablas sin sufijo contienen datos sintéticos: `bloques` tiene 2 registros
   genéricos y `espacios` tiene 3 aulas de ejemplo.

**Demo/legacy:** `bloques`, `espacios`, `puntos_interes`, `vias` y
`limite_campus`. La vista `v_resumen_bloques` resume esas tablas demo, no el
levantamiento real; por eso no se consume en los endpoints principales. La API
las expone únicamente con `?incluir_demo=true`.

### 6.3 Sistemas de referencia

- Almacenamiento: **EPSG:9377** (MAGNA-SIRGAS / Origen Nacional).
- Entrega: **EPSG:4326** (WGS 84, lon/lat) para GeoJSON y Leaflet/MapLibre.
- Transformación: `ST_Transform(geom, 4326)` y `ST_Force2D` para eliminar la
  dimensión Z de las geometrías que la tengan.
- Filtro espacial: el bbox llega en EPSG:4326 y se transforma a EPSG:9377 con
  `ST_Transform(ST_MakeEnvelope(..., 4326), 9377)` para comparar en el SRID
  almacenado.

### 6.4 Calidad de los datos

El dump se conserva intacto porque contiene información real. No se ejecuta
ningún script de saneamiento. Observaciones documentadas:

- `cartografia.salones_real` puede tener `nombre` distinto de `nomenclatu`.
  El backend identifica el salón por `nomenclatu` y no asume igualdad.
- `academico.espacios_catalogo` conserva la observación de `MF106-1` y algún
  `tipo_recurso` en mayúsculas (`AULA INFORMATICA`). Los filtros usan `ILIKE`,
  por lo que no se ven afectados.
- `academico.asignaturas.codigo` está vacío en los datos actuales. La búsqueda
  por asignatura funciona por nombre.
- Solo 4 de los 7 espacios tienen horarios cargados (`MF106-1`, `MF106-2`,
  `MF107`, `MF108`). `MF109`, `MF110` y `MF111` devuelven un estado vacío
  explícito.

Estas diferencias se dejan para revisión funcional, no se corrigen desde el
backend.

---

## 7. Integración de Alembic

### 7.1 Configuración

`alembic/env.py` usa:

- `include_schemas=True`.
- `target_metadata = Base.metadata`, con los modelos de `academico` y
  `cartografia` real.
- `include_object` para excluir:
  - esquemas distintos de `academico` y `cartografia`;
  - tablas que no estén declaradas en los modelos;
  - vistas, secuencias y objetos del sistema.
- `compare_type=True` y `compare_server_default=False`.

### 7.2 Migración base

`0001_baseline` es idempotente:

```sql
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE SCHEMA IF NOT EXISTS academico;
CREATE SCHEMA IF NOT EXISTS cartografia;
```

No recrea tablas ni borra datos. El `downgrade` no es destructivo. En una base
restaurada, `alembic upgrade head` solo registra la versión en
`public.alembic_version`.

### 7.3 Verificación

```text
$ alembic current
0001_baseline (head)

$ alembic check
No new upgrade operations detected.
```

Los modelos declaran tipos, nulabilidad, llaves foráneas, restricciones únicas
e índices con los mismos nombres del dump, de modo que la comparación sea
limpia.

---

## 8. Diseño de la API

### 8.1 Endpoints

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/v1/salud` | Conexión, PostGIS y SRID. |
| GET | `/api/v1/geovisor/capas` | Todas las capas en GeoJSON. |
| GET | `/api/v1/geovisor/capas/catalogo` | Metadatos y conteos. |
| GET | `/api/v1/geovisor/capas/{capa}` | Una capa específica. |
| GET | `/api/v1/espacios` | Catálogo de espacios con filtros. |
| GET | `/api/v1/horarios` | Horarios por espacio, asignatura o docente. |

### 8.2 Capas

`GET /api/v1/geovisor/capas` devuelve una `FeatureCollection`. Cada feature
incluye `id`, `geometry` y `properties`. Las propiedades incorporan
`capa`, `capa_nombre` y `capa_grupo` para que el frontend no dependa de la
posición de la capa en la respuesta.

Parámetros:

- `capas`: subconjunto separado por comas.
- `bbox`: filtro espacial en EPSG:4326.
- `limite`: máximo por capa (1–20000).
- `incluir_demo`: expone las capas legacy.

Errores:

- `404` si la capa no existe o es demo y no se habilitó.
- `422` si el bbox es inválido.

### 8.3 Espacios

`GET /api/v1/espacios` une `academico.espacios_catalogo` con
`cartografia.salones_real`. Devuelve:

- datos académicos (nomenclatura, edificio, tipo, capacidad, periodo);
- datos cartográficos (bloque, piso, área, geometría y centro);
- `total_horarios`, calculado con una subconsulta.

Filtros: `bloque`, `edificio`, `tipo`, `codigo`, `q`, `periodo`, `limite` y
`desplazamiento`. Todos los filtros de texto usan `ILIKE` y parámetros
vinculados.

### 8.4 Horarios

`GET /api/v1/horarios` consulta `academico.v_horarios_detalle` y hace
`LEFT JOIN cartografia.salones_real` por `cartografia_espacio_id`.

Flujo:

1. Se obtienen los periodos disponibles y se resuelve el más reciente si el
   cliente no envía `periodo`.
2. Se aplican filtros parametrizados por espacio, asignatura, docente, día y
   grupo.
3. Se cuenta el total y se pagina.
4. Se adjunta la geometría y el centro del salón transformados a EPSG:4326.
5. Si el total es cero, se devuelve `total=0`, `items=[]` y un `mensaje`
   explicativo. Si se consultó un espacio, `espacio_encontrado` indica si existe
   en el catálogo.

El día se normaliza sin tildes (`Miércoles` → `Miercoles`) para que coincida
con los valores almacenados.

### 8.5 Códigos de estado

| Código | Uso |
|---|---|
| 200 | Consulta exitosa, incluso con lista vacía. |
| 404 | Capa inexistente o demo no habilitada. |
| 422 | Parámetro inválido (bbox o día). |
| 503 | Base de datos no disponible en `/salud`. |

---

## 9. Flujo de datos entre mapa y horarios

```text
1. El frontend pide /geovisor/capas
   → FastAPI consulta las tablas reales en EPSG:9377
   → ST_Transform a EPSG:4326
   → FeatureCollection

2. El usuario hace clic en un salón
   → el frontend lee properties.nomenclatu (por ejemplo MF107)
   → pide /horarios?espacio=MF107

3. FastAPI consulta v_horarios_detalle
   → filtra por espacio y periodo
   → une con salones_real por cartografia_espacio_id
   → devuelve franjas + polígono + centro en EPSG:4326

4. El frontend agrupa por día y hora
   → pinta el horario semanal
   → si total=0, muestra el mensaje del backend
```

El identificador estable para vincular mapa y horarios es
`cartografia_espacio_id` / `nomenclatu`; no se usa el nombre visible.

---

## 10. Pruebas y verificación

### 10.1 Script de base de datos

`python scripts/verificar_bd.py` comprueba conexión, PostGIS, SRID 9377,
esquemas, vista de horarios y conteos. No modifica datos.

### 10.2 Pruebas de integración

```text
$ pytest -q
.........................                                                [100%]
25 passed
```

Casos cubiertos:

- Salud y raíz.
- FeatureCollection, capas reales y capa demo oculta/visible.
- Catálogo y bbox.
- Coordenadas en EPSG:4326.
- Espacios por código, bloque, tipo, periodo, paginación y búsqueda vacía.
- Horarios por espacio, asignatura, docente, día con tilde y filtros
  combinados.
- Salón sin horarios (`MF109`).
- Espacio inexistente.

Las pruebas se omiten automáticamente si la base de datos no está disponible,
para no romper la ejecución en entornos sin PostgreSQL.

---

## 11. Decisiones y limitaciones

### Decisiones

- SQL explícito para aprovechar PostGIS y mantener consultas auditables.
- Modelos ORM solo como contrato de Alembic.
- SRID 9377 en almacenamiento y 4326 en entrega.
- Capas demo ocultas por defecto.
- Respuestas vacías con `200` y mensaje, no con `404`, porque el recurso
  consultado (el salón o la asignatura) sí existe.
- Datos reales sin saneamiento automático.

### Limitaciones actuales

- Sin autenticación ni cuotas de uso.
- Sin caché de respuestas GeoJSON.
- `limite` por capa evita respuestas gigantes, pero no hay paginación espacial.
- `codigo_asignatura` está vacío en los datos, así que la búsqueda por código
  de asignatura no produce resultados todavía.
- No hay endpoint de edición ni de administración.
- Las capas demo dependen de tablas sintéticas que podrían eliminarse en el
  futuro.

---

## 12. Trabajo futuro

1. Fase 3: frontend React con Leaflet/MapLibre, panel de capas y horario
   semanal.
2. Añadir caché HTTP para capas estáticas.
3. Incorporar autenticación si se exponen datos administrativos.
4. Completar los horarios de `MF109`, `MF110` y `MF111` cuando estén
   disponibles.
5. Evaluar la depuración o eliminación de las tablas demo/legacy.
6. Añadir un endpoint de periodos disponibles para el selector del frontend.
7. Exportar el documento técnico y el manual de usuario a PDF (Fase 4).

---

## 13. Anexos

### 13.1 Comandos útiles

```powershell
cd backend
.\.venv\Scripts\Activate.ps1

python scripts\verificar_bd.py
alembic current
alembic upgrade head
alembic check
uvicorn app.main:app --reload --port 8000
pytest -q
```

### 13.2 Consultas de verificación

```sql
-- SRID y PostGIS
SELECT PostGIS_Version();
SELECT srid FROM spatial_ref_sys WHERE srid = 9377;

-- Salones y horarios
SELECT id, nomenclatu, nombre FROM cartografia.salones_real ORDER BY id;
SELECT espacio, count(*) FROM academico.v_horarios_detalle GROUP BY espacio;

-- Periodos
SELECT DISTINCT periodo FROM academico.horarios ORDER BY periodo;
```

### 13.3 Referencias del repositorio

- `backend/README.md`: guía de instalación y uso del backend.
- `database/README.md`: restauración y verificación de la base.
- `backend/tests/`: pruebas de integración.
- `backend/app/services/`: consultas SQL y transformación GeoJSON.
