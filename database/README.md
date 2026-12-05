# Base de datos - Campus Unipamplona

## Contenido

- `campus_unipamplona.sql`: dump **real** de PostgreSQL 16 con PostGIS.
  Incluye la creación de la base, los esquemas `academico` y `cartografia`,
  tablas, vistas, índices, llaves foráneas y datos del campus.
- No se incluye ningún script de saneamiento. Los datos se conservan tal como
  fueron levantados y revisados, porque corresponden a información real.

> El dump fue generado con `pg_dump` 16.15 y usa las instrucciones `\connect`,
> `\restrict` y `\unrestrict`. Debe restaurarse con `psql`, no con un editor SQL
> genérico.

## Requisitos

- PostgreSQL 16.
- Extensión PostGIS 3.x (el dump ejecuta `CREATE EXTENSION IF NOT EXISTS postgis`).
- Espacio en disco suficiente para una base pequeña (el dump pesa ~230 KB).

## Restauración

### Opción A: instancia limpia (recomendada)

El dump crea la base y se conecta a ella automáticamente:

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

### Opción B: la base ya existe

El `CREATE DATABASE` del dump fallará con “database already exists”. Puede
ignorar ese error (psql continúa por defecto) o restaurar en una instancia
limpia. Si el locale `es_CO.UTF-8` no existe en su sistema (frecuente en
Windows), cree la base manualmente y luego restaure sobre ella:

```powershell
$env:PGPASSWORD = "postgres"
& "C:\Program Files\PostgreSQL\16\bin\createdb.exe" -U postgres -h localhost `
  -E UTF8 -T template0 campus_unipamplona

& "C:\Program Files\PostgreSQL\16\bin\psql.exe" -U postgres -h localhost `
  -d campus_unipamplona -v ON_ERROR_STOP=0 `
  -f .\database\campus_unipamplona.sql
```

## Verificación

Conéctese a la base y compruebe PostGIS, esquemas, SRID y conteos:

```sql
SELECT PostGIS_Version();
SELECT schema_name FROM information_schema.schemata
WHERE schema_name IN ('academico', 'cartografia');
SELECT srid FROM spatial_ref_sys WHERE srid = 9377;

SELECT count(*) FROM cartografia.salones_real;
SELECT count(*) FROM cartografia.edificios_real;
SELECT count(*) FROM academico.horarios;
```

También puede usar el diagnóstico del backend, que valida todo lo anterior sin
modificar datos:

```powershell
cd backend
.\.venv\Scripts\Activate.ps1
python scripts\verificar_bd.py
```

Resultado esperado en la base actual:

| Elemento | Valor |
|---|---:|
| PostgreSQL | 16.x |
| PostGIS | 3.x |
| SRID de almacenamiento | 9377 |
| `cartografia.campus_real` | 1 |
| `cartografia.edificios_real` | 25 |
| `cartografia.salones_real` | 7 |
| `cartografia.senderos_real` | 13 |
| `cartografia.vias_real` | 4 |
| `cartografia.puntosint_real` | 17 |
| `cartografia.zonasverdes_real` | 1 |
| `cartografia.deportes_real` | 7 |
| `academico.asignaturas` | 32 |
| `academico.docentes` | 31 |
| `academico.espacios_catalogo` | 7 |
| `academico.horarios` | 218 |

## Esquema

### `academico`

| Tabla / vista | Descripción |
|---|---|
| `asignaturas` | Catálogo de asignaturas. |
| `docentes` | Catálogo de docentes. |
| `espacios_catalogo` | Salones/espacios académicos y vínculo con cartografía. |
| `horarios` | Franjas horarias por espacio, asignatura, docente y periodo. |
| `v_horarios_detalle` | Vista que une horarios con espacio, asignatura y docente. |

La vista `v_horarios_detalle` es la fuente del endpoint `/api/v1/horarios`.

### `cartografia`

| Tabla / vista | Uso |
|---|---|
| `campus_real` | Producción: límite del campus. |
| `edificios_real` | Producción: edificaciones. |
| `salones_real` | Producción: salones; referenciada por `espacios_catalogo`. |
| `senderos_real` | Producción: senderos peatonales. |
| `vias_real` | Producción: vías vehiculares. |
| `puntosint_real` | Producción: puntos de interés. |
| `zonasverdes_real` | Producción: zonas verdes. |
| `deportes_real` | Producción: escenarios deportivos. |
| `bloques` | Demo/legacy: bloques sintéticos. |
| `espacios` | Demo/legacy: espacios sintéticos. |
| `puntos_interes` | Demo/legacy: puntos sintéticos. |
| `vias` | Demo/legacy: vías sintéticas. |
| `limite_campus` | Demo/legacy: límite sintético. |
| `v_resumen_bloques` | Vista de resumen de `bloques`/`espacios` demo. |
| `v_espacios_detalle` | Vista de espacios demo con su bloque. |
| `v_espacios_por_tipo` | Vista de conteo de espacios demo por tipo. |

Todas las geometrías están almacenadas en **EPSG:9377**. La API las transforma
a **EPSG:4326** antes de entregarlas como GeoJSON.

## Decisiones sobre los datos

- **Producción:** se consumen las tablas `*_real`.
- **Demo/legacy:** `bloques`, `espacios`, `puntos_interes`, `vias` y
  `limite_campus` no se consumen por defecto. La API las expone solo con
  `?incluir_demo=true`.
- **`v_resumen_bloques`:** resume las tablas demo, no el levantamiento real. No
  se usa en producción ni en los endpoints principales.
- **Datos reales:** no se aplica saneamiento ni se corrigen valores. Las
  diferencias menores observadas se documentan pero se dejan intactas:
  - `cartografia.salones_real.nombre` puede diferir de `nomenclatu`.
  - `academico.espacios_catalogo` tiene la observación de `MF106-1` y algún
    `tipo_recurso` en mayúsculas (`AULA INFORMATICA`).
  - `academico.asignaturas.codigo` está vacío en los registros actuales.

## Seguridad y credenciales

- El dump fue creado con el usuario `postgres` y así queda registrado como
  propietario de los objetos.
- No incluya contraseñas reales en el repositorio. El backend lee la conexión
  desde `backend/.env`, que está ignorado por Git.
- Para producción, cree un usuario de base de datos con permisos mínimos y
  ajuste `DATABASE_URL`.
