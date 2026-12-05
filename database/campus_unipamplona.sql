--
-- PostgreSQL database dump
--

\restrict ewhXjtmAsSmsSDKDkecRMzlhcvRVrwSWn9X05Kzx9uttNw5co4vGLMEyJLj7vUU

-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: campus_unipamplona; Type: DATABASE; Schema: -; Owner: postgres
--

CREATE DATABASE campus_unipamplona WITH TEMPLATE = template0 ENCODING = 'UTF8' LOCALE_PROVIDER = libc LOCALE = 'es_CO.UTF-8';


ALTER DATABASE campus_unipamplona OWNER TO postgres;

\unrestrict ewhXjtmAsSmsSDKDkecRMzlhcvRVrwSWn9X05Kzx9uttNw5co4vGLMEyJLj7vUU
\connect campus_unipamplona
\restrict ewhXjtmAsSmsSDKDkecRMzlhcvRVrwSWn9X05Kzx9uttNw5co4vGLMEyJLj7vUU

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: academico; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA academico;


ALTER SCHEMA academico OWNER TO postgres;

--
-- Name: cartografia; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA cartografia;


ALTER SCHEMA cartografia OWNER TO postgres;

--
-- Name: postgis; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA public;


--
-- Name: EXTENSION postgis; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION postgis IS 'PostGIS geometry and geography spatial types and functions';


--
-- Name: fn_asignar_bloque(); Type: FUNCTION; Schema: cartografia; Owner: postgres
--

CREATE FUNCTION cartografia.fn_asignar_bloque() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.bloque_id IS NULL THEN
        SELECT b.gid
          INTO NEW.bloque_id
          FROM cartografia.bloques b
         WHERE ST_Contains(b.geom, ST_PointOnSurface(NEW.geom))
         LIMIT 1;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION cartografia.fn_asignar_bloque() OWNER TO postgres;

--
-- Name: fn_espacio_mas_cercano(character varying, double precision, double precision); Type: FUNCTION; Schema: cartografia; Owner: postgres
--

CREATE FUNCTION cartografia.fn_espacio_mas_cercano(p_tipo character varying, p_x double precision, p_y double precision) RETURNS TABLE(nombre character varying, bloque character varying, distancia_m numeric)
    LANGUAGE sql STABLE
    AS $$
    SELECT e.nombre, b.codigo,
           ROUND(ST_Distance(e.geom, ref.geom)::numeric, 1)
    FROM   cartografia.espacios e
    LEFT JOIN cartografia.bloques b ON b.gid = e.bloque_id,
           (SELECT ST_SetSRID(ST_MakePoint(p_x, p_y), 9377) AS geom) ref
    WHERE  e.tipo = p_tipo
    ORDER  BY e.geom <-> ref.geom
    LIMIT  1;
$$;


ALTER FUNCTION cartografia.fn_espacio_mas_cercano(p_tipo character varying, p_x double precision, p_y double precision) OWNER TO postgres;

--
-- Name: fn_fecha_actualizacion(); Type: FUNCTION; Schema: cartografia; Owner: postgres
--

CREATE FUNCTION cartografia.fn_fecha_actualizacion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.fecha_actualizacion := now();
    RETURN NEW;
END;
$$;


ALTER FUNCTION cartografia.fn_fecha_actualizacion() OWNER TO postgres;

--
-- Name: fn_preparar_poligono(); Type: FUNCTION; Schema: cartografia; Owner: postgres
--

CREATE FUNCTION cartografia.fn_preparar_poligono() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT ST_IsValid(NEW.geom) THEN
        NEW.geom := ST_Multi(ST_CollectionExtract(ST_MakeValid(NEW.geom), 3));
    END IF;

    NEW.area_m2 := ROUND(ST_Area(NEW.geom)::numeric, 2);

    IF to_jsonb(NEW) ? 'fecha_actualizacion' THEN
        NEW.fecha_actualizacion := now();
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION cartografia.fn_preparar_poligono() OWNER TO postgres;

--
-- Name: fn_preparar_via(); Type: FUNCTION; Schema: cartografia; Owner: postgres
--

CREATE FUNCTION cartografia.fn_preparar_via() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.longitud_m := ROUND(ST_Length(NEW.geom)::numeric, 2);
    NEW.fecha_actualizacion := now();
    RETURN NEW;
END;
$$;


ALTER FUNCTION cartografia.fn_preparar_via() OWNER TO postgres;

--
-- Name: fn_puntos_cercanos(double precision, double precision, double precision); Type: FUNCTION; Schema: cartografia; Owner: postgres
--

CREATE FUNCTION cartografia.fn_puntos_cercanos(p_lon double precision, p_lat double precision, p_radio_m double precision DEFAULT 100) RETURNS TABLE(nombre character varying, categoria character varying, distancia_m numeric)
    LANGUAGE sql STABLE
    AS $$
    SELECT p.nombre, p.categoria,
           ROUND(ST_Distance(p.geom, ref.geom)::numeric, 1)
    FROM   cartografia.puntos_interes p,
           (SELECT ST_Transform(ST_SetSRID(ST_MakePoint(p_lon, p_lat), 4326), 9377) AS geom) ref
    WHERE  ST_DWithin(p.geom, ref.geom, p_radio_m)
    ORDER  BY ST_Distance(p.geom, ref.geom);
$$;


ALTER FUNCTION cartografia.fn_puntos_cercanos(p_lon double precision, p_lat double precision, p_radio_m double precision) OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: asignaturas; Type: TABLE; Schema: academico; Owner: postgres
--

CREATE TABLE academico.asignaturas (
    id integer NOT NULL,
    codigo character varying(30),
    nombre character varying(150) NOT NULL
);


ALTER TABLE academico.asignaturas OWNER TO postgres;

--
-- Name: asignaturas_id_seq; Type: SEQUENCE; Schema: academico; Owner: postgres
--

CREATE SEQUENCE academico.asignaturas_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE academico.asignaturas_id_seq OWNER TO postgres;

--
-- Name: asignaturas_id_seq; Type: SEQUENCE OWNED BY; Schema: academico; Owner: postgres
--

ALTER SEQUENCE academico.asignaturas_id_seq OWNED BY academico.asignaturas.id;


--
-- Name: docentes; Type: TABLE; Schema: academico; Owner: postgres
--

CREATE TABLE academico.docentes (
    id integer NOT NULL,
    nombre character varying(150) NOT NULL
);


ALTER TABLE academico.docentes OWNER TO postgres;

--
-- Name: docentes_id_seq; Type: SEQUENCE; Schema: academico; Owner: postgres
--

CREATE SEQUENCE academico.docentes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE academico.docentes_id_seq OWNER TO postgres;

--
-- Name: docentes_id_seq; Type: SEQUENCE OWNED BY; Schema: academico; Owner: postgres
--

ALTER SEQUENCE academico.docentes_id_seq OWNED BY academico.docentes.id;


--
-- Name: espacios_catalogo; Type: TABLE; Schema: academico; Owner: postgres
--

CREATE TABLE academico.espacios_catalogo (
    id integer NOT NULL,
    nomenclatura character varying(30) NOT NULL,
    edificio character varying(100) NOT NULL,
    tipo_recurso character varying(50) NOT NULL,
    capacidad integer,
    periodo character varying(10) NOT NULL,
    cartografia_espacio_id integer,
    fuente text,
    observaciones text,
    CONSTRAINT espacios_catalogo_capacidad_check CHECK ((capacidad >= 0))
);


ALTER TABLE academico.espacios_catalogo OWNER TO postgres;

--
-- Name: espacios_catalogo_id_seq; Type: SEQUENCE; Schema: academico; Owner: postgres
--

CREATE SEQUENCE academico.espacios_catalogo_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE academico.espacios_catalogo_id_seq OWNER TO postgres;

--
-- Name: espacios_catalogo_id_seq; Type: SEQUENCE OWNED BY; Schema: academico; Owner: postgres
--

ALTER SEQUENCE academico.espacios_catalogo_id_seq OWNED BY academico.espacios_catalogo.id;


--
-- Name: horarios; Type: TABLE; Schema: academico; Owner: postgres
--

CREATE TABLE academico.horarios (
    id integer NOT NULL,
    espacio_id integer NOT NULL,
    asignatura_id integer NOT NULL,
    docente_id integer,
    dia character varying(10) NOT NULL,
    hora_inicio time without time zone NOT NULL,
    hora_fin time without time zone NOT NULL,
    grupo character varying(10),
    periodo character varying(10) NOT NULL,
    fuente text,
    observaciones text,
    CONSTRAINT chk_horario_rango CHECK ((hora_inicio < hora_fin)),
    CONSTRAINT horarios_dia_check CHECK (((dia)::text = ANY ((ARRAY['Lunes'::character varying, 'Martes'::character varying, 'Miercoles'::character varying, 'Jueves'::character varying, 'Viernes'::character varying, 'Sabado'::character varying])::text[])))
);


ALTER TABLE academico.horarios OWNER TO postgres;

--
-- Name: horarios_id_seq; Type: SEQUENCE; Schema: academico; Owner: postgres
--

CREATE SEQUENCE academico.horarios_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE academico.horarios_id_seq OWNER TO postgres;

--
-- Name: horarios_id_seq; Type: SEQUENCE OWNED BY; Schema: academico; Owner: postgres
--

ALTER SEQUENCE academico.horarios_id_seq OWNED BY academico.horarios.id;


--
-- Name: v_horarios_detalle; Type: VIEW; Schema: academico; Owner: postgres
--

CREATE VIEW academico.v_horarios_detalle AS
 SELECT ec.nomenclatura AS espacio,
    ec.edificio,
    ec.tipo_recurso,
    ec.capacidad,
    a.codigo AS codigo_asignatura,
    a.nombre AS asignatura,
    d.nombre AS docente,
    h.dia,
    h.hora_inicio,
    h.hora_fin,
    h.grupo,
    h.periodo,
    ec.cartografia_espacio_id
   FROM (((academico.horarios h
     JOIN academico.espacios_catalogo ec ON ((ec.id = h.espacio_id)))
     JOIN academico.asignaturas a ON ((a.id = h.asignatura_id)))
     LEFT JOIN academico.docentes d ON ((d.id = h.docente_id)));


ALTER VIEW academico.v_horarios_detalle OWNER TO postgres;

--
-- Name: bloques; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.bloques (
    gid integer NOT NULL,
    codigo character varying(10) NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    num_pisos smallint,
    area_m2 numeric(14,2),
    fecha_actualizacion timestamp without time zone DEFAULT now(),
    geom public.geometry(MultiPolygon,9377) NOT NULL,
    CONSTRAINT bloques_num_pisos_check CHECK ((num_pisos > 0))
);


ALTER TABLE cartografia.bloques OWNER TO postgres;

--
-- Name: bloques_gid_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.bloques_gid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.bloques_gid_seq OWNER TO postgres;

--
-- Name: bloques_gid_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.bloques_gid_seq OWNED BY cartografia.bloques.gid;


--
-- Name: campus_real; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.campus_real (
    id integer NOT NULL,
    oid_ numeric(10,0),
    name character varying(254),
    folderpath character varying(254),
    symbolid numeric(10,0),
    altmode numeric(5,0),
    base numeric(18,11),
    clamped numeric(5,0),
    extruded numeric(5,0),
    snippet character varying(254),
    popupinfo character varying(254),
    shape_leng numeric(18,11),
    shape_area numeric(18,11),
    geom public.geometry(PolygonZ,9377)
);


ALTER TABLE cartografia.campus_real OWNER TO postgres;

--
-- Name: campus_real_id_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.campus_real_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.campus_real_id_seq OWNER TO postgres;

--
-- Name: campus_real_id_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.campus_real_id_seq OWNED BY cartografia.campus_real.id;


--
-- Name: deportes_real; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.deportes_real (
    id integer NOT NULL,
    nombre character varying(50),
    tipo character varying(50),
    estado character varying(50),
    area numeric(18,11),
    geom public.geometry(MultiPolygon,9377)
);


ALTER TABLE cartografia.deportes_real OWNER TO postgres;

--
-- Name: deportes_real_backup; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.deportes_real_backup (
    id integer,
    nombre character varying(50),
    tipo character varying(50),
    estado character varying(50),
    area numeric(18,11),
    geom public.geometry(Polygon,9377)
);


ALTER TABLE cartografia.deportes_real_backup OWNER TO postgres;

--
-- Name: deportes_real_id_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.deportes_real_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.deportes_real_id_seq OWNER TO postgres;

--
-- Name: deportes_real_id_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.deportes_real_id_seq OWNED BY cartografia.deportes_real.id;


--
-- Name: edificios; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.edificios (
    gid integer NOT NULL,
    bloque_id integer,
    nombre character varying(100) NOT NULL,
    uso character varying(50),
    anio_construccion smallint,
    area_m2 numeric(14,2),
    fecha_actualizacion timestamp without time zone DEFAULT now(),
    geom public.geometry(MultiPolygon,9377) NOT NULL
);


ALTER TABLE cartografia.edificios OWNER TO postgres;

--
-- Name: edificios_gid_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.edificios_gid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.edificios_gid_seq OWNER TO postgres;

--
-- Name: edificios_gid_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.edificios_gid_seq OWNED BY cartografia.edificios.gid;


--
-- Name: edificios_real; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.edificios_real (
    id integer NOT NULL,
    nombre character varying(50),
    tipo character varying(50),
    num_pisos numeric(5,0),
    facultad character varying(50),
    estado character varying(50),
    observ character varying(50),
    area numeric(18,11),
    geom public.geometry(MultiPolygon,9377)
);


ALTER TABLE cartografia.edificios_real OWNER TO postgres;

--
-- Name: edificios_real_id_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.edificios_real_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.edificios_real_id_seq OWNER TO postgres;

--
-- Name: edificios_real_id_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.edificios_real_id_seq OWNED BY cartografia.edificios_real.id;


--
-- Name: espacios; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.espacios (
    gid integer NOT NULL,
    bloque_id integer,
    codigo character varying(20),
    nombre character varying(100) NOT NULL,
    tipo character varying(40) NOT NULL,
    piso smallint DEFAULT 1,
    capacidad integer,
    area_m2 numeric(14,2),
    fecha_actualizacion timestamp without time zone DEFAULT now(),
    geom public.geometry(MultiPolygon,9377) NOT NULL,
    CONSTRAINT espacios_capacidad_check CHECK ((capacidad >= 0)),
    CONSTRAINT espacios_tipo_check CHECK (((tipo)::text = ANY ((ARRAY['aula'::character varying, 'laboratorio'::character varying, 'oficina'::character varying, 'biblioteca'::character varying, 'auditorio'::character varying, 'cafeteria'::character varying, 'zona_comun'::character varying, 'deportivo'::character varying, 'otro'::character varying])::text[])))
);


ALTER TABLE cartografia.espacios OWNER TO postgres;

--
-- Name: espacios_gid_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.espacios_gid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.espacios_gid_seq OWNER TO postgres;

--
-- Name: espacios_gid_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.espacios_gid_seq OWNED BY cartografia.espacios.gid;


--
-- Name: limite_campus; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.limite_campus (
    gid integer NOT NULL,
    nombre character varying(100) NOT NULL,
    area_m2 numeric(14,2),
    geom public.geometry(MultiPolygon,9377) NOT NULL
);


ALTER TABLE cartografia.limite_campus OWNER TO postgres;

--
-- Name: limite_campus_gid_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.limite_campus_gid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.limite_campus_gid_seq OWNER TO postgres;

--
-- Name: limite_campus_gid_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.limite_campus_gid_seq OWNED BY cartografia.limite_campus.gid;


--
-- Name: puntos_interes; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.puntos_interes (
    gid integer NOT NULL,
    nombre character varying(100) NOT NULL,
    categoria character varying(40) NOT NULL,
    descripcion text,
    fecha_actualizacion timestamp without time zone DEFAULT now(),
    geom public.geometry(Point,9377) NOT NULL
);


ALTER TABLE cartografia.puntos_interes OWNER TO postgres;

--
-- Name: puntos_interes_gid_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.puntos_interes_gid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.puntos_interes_gid_seq OWNER TO postgres;

--
-- Name: puntos_interes_gid_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.puntos_interes_gid_seq OWNED BY cartografia.puntos_interes.gid;


--
-- Name: puntosint_real; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.puntosint_real (
    id integer NOT NULL,
    nombre character varying(80),
    categoria character varying(80),
    descripc character varying(80),
    geom public.geometry(Point,9377)
);


ALTER TABLE cartografia.puntosint_real OWNER TO postgres;

--
-- Name: puntosint_real_id_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.puntosint_real_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.puntosint_real_id_seq OWNER TO postgres;

--
-- Name: puntosint_real_id_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.puntosint_real_id_seq OWNED BY cartografia.puntosint_real.id;


--
-- Name: salones_real; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.salones_real (
    id integer NOT NULL,
    nomenclatu character varying(20),
    nombre character varying(80),
    bloque character varying(50),
    edificio character varying(80),
    piso numeric(2,0),
    tipo character varying(30),
    capacidad numeric(5,0),
    area_m2 numeric(10,6),
    geom public.geometry(Polygon,9377)
);


ALTER TABLE cartografia.salones_real OWNER TO postgres;

--
-- Name: salones_real_id_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.salones_real_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.salones_real_id_seq OWNER TO postgres;

--
-- Name: salones_real_id_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.salones_real_id_seq OWNED BY cartografia.salones_real.id;


--
-- Name: senderos_real; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.senderos_real (
    id integer NOT NULL,
    nombre character varying(80),
    material character varying(30),
    estado character varying(15),
    long_m numeric(10,2),
    geom public.geometry(LineString,9377)
);


ALTER TABLE cartografia.senderos_real OWNER TO postgres;

--
-- Name: senderos_real_id_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.senderos_real_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.senderos_real_id_seq OWNER TO postgres;

--
-- Name: senderos_real_id_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.senderos_real_id_seq OWNED BY cartografia.senderos_real.id;


--
-- Name: v_espacios_detalle; Type: VIEW; Schema: cartografia; Owner: postgres
--

CREATE VIEW cartografia.v_espacios_detalle AS
 SELECT e.gid,
    e.codigo,
    e.nombre AS espacio,
    e.tipo,
    e.piso,
    e.capacidad,
    e.area_m2,
    b.nombre AS bloque,
    e.geom
   FROM (cartografia.espacios e
     LEFT JOIN cartografia.bloques b ON ((b.gid = e.bloque_id)));


ALTER VIEW cartografia.v_espacios_detalle OWNER TO postgres;

--
-- Name: v_espacios_por_tipo; Type: VIEW; Schema: cartografia; Owner: postgres
--

CREATE VIEW cartografia.v_espacios_por_tipo AS
 SELECT b.codigo AS bloque,
    e.tipo,
    count(*) AS cantidad,
    round(sum(e.area_m2), 2) AS area_total_m2
   FROM (cartografia.espacios e
     JOIN cartografia.bloques b ON ((b.gid = e.bloque_id)))
  GROUP BY b.codigo, e.tipo
  ORDER BY b.codigo, e.tipo;


ALTER VIEW cartografia.v_espacios_por_tipo OWNER TO postgres;

--
-- Name: v_resumen_bloques; Type: VIEW; Schema: cartografia; Owner: postgres
--

CREATE VIEW cartografia.v_resumen_bloques AS
SELECT
    NULL::integer AS gid,
    NULL::character varying(10) AS codigo,
    NULL::character varying(100) AS nombre,
    NULL::smallint AS num_pisos,
    NULL::numeric(14,2) AS area_bloque_m2,
    NULL::bigint AS total_espacios,
    NULL::numeric AS area_espacios_m2,
    NULL::bigint AS capacidad_total,
    NULL::public.geometry(MultiPolygon,9377) AS geom;


ALTER VIEW cartografia.v_resumen_bloques OWNER TO postgres;

--
-- Name: vias; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.vias (
    gid integer NOT NULL,
    nombre character varying(100),
    tipo character varying(30),
    longitud_m numeric(12,2),
    fecha_actualizacion timestamp without time zone DEFAULT now(),
    geom public.geometry(MultiLineString,9377) NOT NULL,
    CONSTRAINT vias_tipo_check CHECK (((tipo)::text = ANY ((ARRAY['vehicular'::character varying, 'peatonal'::character varying, 'ciclorruta'::character varying, 'mixta'::character varying])::text[])))
);


ALTER TABLE cartografia.vias OWNER TO postgres;

--
-- Name: vias_gid_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.vias_gid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.vias_gid_seq OWNER TO postgres;

--
-- Name: vias_gid_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.vias_gid_seq OWNED BY cartografia.vias.gid;


--
-- Name: vias_real; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.vias_real (
    id integer NOT NULL,
    nombre character varying(80),
    tipo_via character varying(25),
    superficie character varying(25),
    estado character varying(20),
    long_m numeric(10,2),
    geom public.geometry(LineString,9377)
);


ALTER TABLE cartografia.vias_real OWNER TO postgres;

--
-- Name: vias_real_id_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.vias_real_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.vias_real_id_seq OWNER TO postgres;

--
-- Name: vias_real_id_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.vias_real_id_seq OWNED BY cartografia.vias_real.id;


--
-- Name: zonasverdes_real; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.zonasverdes_real (
    id integer NOT NULL,
    nombre character varying(80),
    tipo character varying(80),
    estado character varying(80),
    observacio character varying(80),
    area numeric(10,2),
    geom public.geometry(MultiPolygon,9377)
);


ALTER TABLE cartografia.zonasverdes_real OWNER TO postgres;

--
-- Name: zonasverdes_real_backup; Type: TABLE; Schema: cartografia; Owner: postgres
--

CREATE TABLE cartografia.zonasverdes_real_backup (
    id integer,
    nombre character varying(80),
    tipo character varying(80),
    estado character varying(80),
    observacio character varying(80),
    area numeric(10,2),
    geom public.geometry(Polygon,9377)
);


ALTER TABLE cartografia.zonasverdes_real_backup OWNER TO postgres;

--
-- Name: zonasverdes_real_id_seq; Type: SEQUENCE; Schema: cartografia; Owner: postgres
--

CREATE SEQUENCE cartografia.zonasverdes_real_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE cartografia.zonasverdes_real_id_seq OWNER TO postgres;

--
-- Name: zonasverdes_real_id_seq; Type: SEQUENCE OWNED BY; Schema: cartografia; Owner: postgres
--

ALTER SEQUENCE cartografia.zonasverdes_real_id_seq OWNED BY cartografia.zonasverdes_real.id;


--
-- Name: asignaturas id; Type: DEFAULT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.asignaturas ALTER COLUMN id SET DEFAULT nextval('academico.asignaturas_id_seq'::regclass);


--
-- Name: docentes id; Type: DEFAULT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.docentes ALTER COLUMN id SET DEFAULT nextval('academico.docentes_id_seq'::regclass);


--
-- Name: espacios_catalogo id; Type: DEFAULT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.espacios_catalogo ALTER COLUMN id SET DEFAULT nextval('academico.espacios_catalogo_id_seq'::regclass);


--
-- Name: horarios id; Type: DEFAULT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.horarios ALTER COLUMN id SET DEFAULT nextval('academico.horarios_id_seq'::regclass);


--
-- Name: bloques gid; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.bloques ALTER COLUMN gid SET DEFAULT nextval('cartografia.bloques_gid_seq'::regclass);


--
-- Name: campus_real id; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.campus_real ALTER COLUMN id SET DEFAULT nextval('cartografia.campus_real_id_seq'::regclass);


--
-- Name: deportes_real id; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.deportes_real ALTER COLUMN id SET DEFAULT nextval('cartografia.deportes_real_id_seq'::regclass);


--
-- Name: edificios gid; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.edificios ALTER COLUMN gid SET DEFAULT nextval('cartografia.edificios_gid_seq'::regclass);


--
-- Name: edificios_real id; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.edificios_real ALTER COLUMN id SET DEFAULT nextval('cartografia.edificios_real_id_seq'::regclass);


--
-- Name: espacios gid; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.espacios ALTER COLUMN gid SET DEFAULT nextval('cartografia.espacios_gid_seq'::regclass);


--
-- Name: limite_campus gid; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.limite_campus ALTER COLUMN gid SET DEFAULT nextval('cartografia.limite_campus_gid_seq'::regclass);


--
-- Name: puntos_interes gid; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.puntos_interes ALTER COLUMN gid SET DEFAULT nextval('cartografia.puntos_interes_gid_seq'::regclass);


--
-- Name: puntosint_real id; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.puntosint_real ALTER COLUMN id SET DEFAULT nextval('cartografia.puntosint_real_id_seq'::regclass);


--
-- Name: salones_real id; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.salones_real ALTER COLUMN id SET DEFAULT nextval('cartografia.salones_real_id_seq'::regclass);


--
-- Name: senderos_real id; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.senderos_real ALTER COLUMN id SET DEFAULT nextval('cartografia.senderos_real_id_seq'::regclass);


--
-- Name: vias gid; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.vias ALTER COLUMN gid SET DEFAULT nextval('cartografia.vias_gid_seq'::regclass);


--
-- Name: vias_real id; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.vias_real ALTER COLUMN id SET DEFAULT nextval('cartografia.vias_real_id_seq'::regclass);


--
-- Name: zonasverdes_real id; Type: DEFAULT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.zonasverdes_real ALTER COLUMN id SET DEFAULT nextval('cartografia.zonasverdes_real_id_seq'::regclass);


--
-- Data for Name: asignaturas; Type: TABLE DATA; Schema: academico; Owner: postgres
--

INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (1, NULL, 'ALGORITMOS NUMERICOS PARA INGENIERIA');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (2, NULL, 'ARQUITECTURAS EMPRESARIALES');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (3, NULL, 'BASE DE DATOS I');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (4, NULL, 'BASE DE DATOS II');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (5, NULL, 'CIENCIA DE DATOS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (6, NULL, 'DESARROLLO ORIENTADO A PLATAFORMAS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (7, NULL, 'DISEÑO DE PLANTAS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (8, NULL, 'ESTRUCTURA COMPUTACIONALES DISCRETAS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (9, NULL, 'ESTRUCTURA DE DATOS Y ANALISIS DE ALGORITMO');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (10, NULL, 'FUNDAMENTOS DE COMPUTACION PARALELA Y DISTRIBUIDA');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (11, NULL, 'FUNDAMENTOS DE PROGRAMACION');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (12, NULL, 'GESTION DE PROYECTOS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (13, NULL, 'INGENIERIA DEL SOFTWARE I');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (14, NULL, 'INGENIERIA DEL SOFTWARE II');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (15, NULL, 'INGENIERIA DEL SOFTWARE III');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (16, NULL, 'INTRODUCCION A LA INGENIERIA DE SISTEMAS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (17, NULL, 'INVESTIGACION EN INGENIERIA DE SISTEMAS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (18, NULL, 'LEGISLACION INFORMATICA Y ASUNTOS SOCIALES');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (19, NULL, 'LOGICA Y REPRESENTACION DEL CONOCIMIENTO');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (20, NULL, 'MODELADO Y SIMULACION DE SISTEMAS CONTINUOS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (21, NULL, 'MODELADO Y SIMULACION DE SISTEMAS CONTINUOS CARLOS ARTURO PARRA ORTEGA');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (22, NULL, 'MODELADO Y SIMULACION DE SISTEMAS DISCRETOS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (23, NULL, 'PARADIGMAS DE PROGRAMACION');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (24, NULL, 'PENSAMIENTO COMPUTACIONAL');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (25, NULL, 'PLATAFORMAS TECNOLOGICAS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (26, NULL, 'PROGRAMACION ORIENTADA A OBJETOS');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (27, NULL, 'REDES');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (28, NULL, 'SEGURIDAD INFORMATICA');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (29, NULL, 'SISTEMAS DE INFORMACION');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (30, NULL, 'SISTEMAS DE INFORMACION GEOGRAFICA');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (31, NULL, 'SISTEMAS INTELIGENTES');
INSERT INTO academico.asignaturas (id, codigo, nombre) VALUES (32, NULL, 'TEORIA DE LA COMPUTACION');


--
-- Data for Name: docentes; Type: TABLE DATA; Schema: academico; Owner: postgres
--

INSERT INTO academico.docentes (id, nombre) VALUES (1, 'ANDRES FERNANDO MOGOLLON CABEZA');
INSERT INTO academico.docentes (id, nombre) VALUES (2, 'AUGUSTO RAMIRO BRUGES ROMERO');
INSERT INTO academico.docentes (id, nombre) VALUES (3, 'AVILIO VILLAMIZAR ESTRADA');
INSERT INTO academico.docentes (id, nombre) VALUES (4, 'CARLOS ARTURO PARRA ORTEGA');
INSERT INTO academico.docentes (id, nombre) VALUES (5, 'CESAR MAURICIO SALAZAR BALAGUERA');
INSERT INTO academico.docentes (id, nombre) VALUES (6, 'DAVID GUSTAVO MEDINA ARDILA');
INSERT INTO academico.docentes (id, nombre) VALUES (7, 'DILAN ANDREY HEREDIA TORRES');
INSERT INTO academico.docentes (id, nombre) VALUES (8, 'DORA MARLENE FERNANDEZ JAIMES');
INSERT INTO academico.docentes (id, nombre) VALUES (9, 'EDGAR ALEXIS ALBORNOZ ESPINEL');
INSERT INTO academico.docentes (id, nombre) VALUES (10, 'EDINSON FERNANDO ARAQUE FLOREZ');
INSERT INTO academico.docentes (id, nombre) VALUES (11, 'FABIO RAFAEL TRIANA BARAJAS');
INSERT INTO academico.docentes (id, nombre) VALUES (12, 'GUSTAVO ADOLFO BAUTISTA GOMEZ');
INSERT INTO academico.docentes (id, nombre) VALUES (13, 'HERNANDO CASTAÑEDA MARIN');
INSERT INTO academico.docentes (id, nombre) VALUES (14, 'JORGE OMAR PORTILLA JAIMES');
INSERT INTO academico.docentes (id, nombre) VALUES (15, 'JOSE DEL CARMEN GELVEZ ARAQUE');
INSERT INTO academico.docentes (id, nombre) VALUES (16, 'JOSE LIVISTON MENDOZA BEJARANO');
INSERT INTO academico.docentes (id, nombre) VALUES (17, 'JOSE ORLANDO MALDONADO BAUTISTA');
INSERT INTO academico.docentes (id, nombre) VALUES (18, 'JUAN ALEJANDRO CARRILLO JAIMES');
INSERT INTO academico.docentes (id, nombre) VALUES (19, 'JUAN MIGUEL GARCIA MENDEZ');
INSERT INTO academico.docentes (id, nombre) VALUES (20, 'LUIS ALBERTO ESTEBAN VILLAMIZAR');
INSERT INTO academico.docentes (id, nombre) VALUES (21, 'LUIS ARMANDO PORTILLA GRANADOS');
INSERT INTO academico.docentes (id, nombre) VALUES (22, 'LUZ MARINA SANTOS JAIMES');
INSERT INTO academico.docentes (id, nombre) VALUES (23, 'MARCO JAVIER OTERO CONTRERAS');
INSERT INTO academico.docentes (id, nombre) VALUES (24, 'MAURICIO ALFREDO ZAFRA AYCARDI');
INSERT INTO academico.docentes (id, nombre) VALUES (25, 'MONICA JULIETH LARA NARANJO');
INSERT INTO academico.docentes (id, nombre) VALUES (26, 'NUBIA ESTELA CARRASCAL MARIN');
INSERT INTO academico.docentes (id, nombre) VALUES (27, 'OLGA LUCIA BLANCO SERRANO');
INSERT INTO academico.docentes (id, nombre) VALUES (28, 'SEBASTIAN ECHAVEZ CADENA');
INSERT INTO academico.docentes (id, nombre) VALUES (29, 'SERGIO YESID GOMEZ DUARTE');
INSERT INTO academico.docentes (id, nombre) VALUES (30, 'WILLIAM MAURICIO ROJAS CONTRERAS');
INSERT INTO academico.docentes (id, nombre) VALUES (31, 'ZULLY YANETH  JAIMES TIBAMOZA');


--
-- Data for Name: espacios_catalogo; Type: TABLE DATA; Schema: academico; Owner: postgres
--

INSERT INTO academico.espacios_catalogo (id, nomenclatura, edificio, tipo_recurso, capacidad, periodo, cartografia_espacio_id, fuente, observaciones) VALUES (1, 'MF107', 'Edificio Marco Fidel Suarez', 'Aula informatica', 18, '2026-2', 2, 'Fotografia del horario MF107', 'Encabezado legible; una foto duplicada fue recibida.');
INSERT INTO academico.espacios_catalogo (id, nomenclatura, edificio, tipo_recurso, capacidad, periodo, cartografia_espacio_id, fuente, observaciones) VALUES (2, 'MF108', 'Edificio Marco Fidel Suarez', 'Aula informatica', 15, '2026-2', 4, 'Fotografia del horario MF108', 'Encabezado legible.');
INSERT INTO academico.espacios_catalogo (id, nomenclatura, edificio, tipo_recurso, capacidad, periodo, cartografia_espacio_id, fuente, observaciones) VALUES (3, 'MF110 (Industrial)', 'Edificio Marco Fidel Suarez', 'Aula informatica', 20, '2026-2', 6, 'Fotografia del horario MF110 (Industrial)', 'Encabezado legible.');
INSERT INTO academico.espacios_catalogo (id, nomenclatura, edificio, tipo_recurso, capacidad, periodo, cartografia_espacio_id, fuente, observaciones) VALUES (4, 'MF111 (Castellana)', 'Edificio Marco Fidel Suarez', 'Laboratorio', 38, '2026-2', 7, 'Fotografia del horario MF111 (Castellana)', 'Encabezado legible.');
INSERT INTO academico.espacios_catalogo (id, nomenclatura, edificio, tipo_recurso, capacidad, periodo, cartografia_espacio_id, fuente, observaciones) VALUES (5, 'MF106-2', 'Edificio Marco Fidel Suarez', 'Aula informatica', 17, '2026-2', 1, 'Fotografia del horario MF106-2', 'Encabezado legible.');
INSERT INTO academico.espacios_catalogo (id, nomenclatura, edificio, tipo_recurso, capacidad, periodo, cartografia_espacio_id, fuente, observaciones) VALUES (6, 'MF106-1', 'Edificio Marco Fidel Suarez', 'Aula informatica', 16, '2026-2', 3, 'Fotografia del horario MF106+1', 'Lectura preliminar del encabezado; confirmar si es necesario.');
INSERT INTO academico.espacios_catalogo (id, nomenclatura, edificio, tipo_recurso, capacidad, periodo, cartografia_espacio_id, fuente, observaciones) VALUES (8, 'MF109', 'Edificio Marco Fidel Suarez', 'AULA INFORMATICA', 20, '2026-2', 5, 'Cartografía del campus', 'Espacio geográfico registrado; horarios académicos pendientes');


--
-- Data for Name: horarios; Type: TABLE DATA; Schema: academico; Owner: postgres
--

INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (1, 1, 27, 22, 'Lunes', '07:00:00', '08:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (2, 1, 27, 22, 'Lunes', '08:00:00', '09:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (3, 1, 27, 22, 'Lunes', '09:00:00', '10:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (4, 1, 14, 27, 'Lunes', '10:00:00', '11:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (5, 1, 14, 27, 'Lunes', '11:00:00', '12:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (6, 1, 10, 18, 'Lunes', '14:00:00', '15:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (7, 1, 10, 18, 'Lunes', '15:00:00', '16:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (8, 1, 10, 18, 'Lunes', '16:00:00', '17:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (9, 1, 27, 22, 'Martes', '07:00:00', '08:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (10, 1, 27, 22, 'Martes', '08:00:00', '09:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (11, 1, 27, 22, 'Martes', '09:00:00', '10:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (12, 1, 14, 27, 'Martes', '10:00:00', '11:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (13, 1, 14, 27, 'Martes', '11:00:00', '12:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (14, 1, 31, 17, 'Martes', '14:00:00', '15:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (15, 1, 31, 17, 'Martes', '15:00:00', '16:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (16, 1, 31, 17, 'Martes', '16:00:00', '17:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (17, 1, 20, 4, 'Martes', '17:00:00', '18:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (18, 1, 20, 4, 'Martes', '18:00:00', '19:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (19, 1, 20, 4, 'Martes', '19:00:00', '20:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (20, 1, 3, 8, 'Miercoles', '06:00:00', '07:00:00', 'C', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (21, 1, 3, 8, 'Miercoles', '07:00:00', '08:00:00', 'C', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (22, 1, 3, 8, 'Miercoles', '08:00:00', '09:00:00', 'C', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (23, 1, 10, 17, 'Miercoles', '09:00:00', '10:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (24, 1, 10, 17, 'Miercoles', '10:00:00', '11:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (25, 1, 10, 17, 'Miercoles', '11:00:00', '12:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (26, 1, 13, 30, 'Miercoles', '14:00:00', '15:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (27, 1, 13, 30, 'Miercoles', '15:00:00', '16:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (28, 1, 28, 22, 'Miercoles', '16:00:00', '17:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (29, 1, 28, 22, 'Miercoles', '17:00:00', '18:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (30, 1, 11, 1, 'Miercoles', '18:00:00', '19:00:00', 'G', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (31, 1, 11, 1, 'Miercoles', '19:00:00', '20:00:00', 'G', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (32, 1, 3, 18, 'Jueves', '06:00:00', '07:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (33, 1, 3, 18, 'Jueves', '07:00:00', '08:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (34, 1, 3, 18, 'Jueves', '08:00:00', '09:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (35, 1, 8, 21, 'Jueves', '09:00:00', '10:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (36, 1, 8, 21, 'Jueves', '10:00:00', '11:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (37, 1, 8, 21, 'Jueves', '11:00:00', '12:00:00', 'A', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (38, 1, 8, 21, 'Jueves', '14:00:00', '15:00:00', 'C', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (39, 1, 8, 21, 'Jueves', '15:00:00', '16:00:00', 'C', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (40, 1, 8, 21, 'Jueves', '16:00:00', '17:00:00', 'C', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (41, 1, 29, 27, 'Jueves', '17:00:00', '18:00:00', 'D', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (42, 1, 29, 27, 'Jueves', '18:00:00', '19:00:00', 'D', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (43, 1, 29, 27, 'Jueves', '19:00:00', '20:00:00', 'D', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (44, 1, 3, 18, 'Viernes', '06:00:00', '07:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (45, 1, 3, 18, 'Viernes', '07:00:00', '08:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (46, 1, 3, 18, 'Viernes', '08:00:00', '09:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (47, 1, 8, 21, 'Viernes', '09:00:00', '10:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (48, 1, 8, 21, 'Viernes', '10:00:00', '11:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (49, 1, 8, 21, 'Viernes', '11:00:00', '12:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (50, 1, 21, 4, 'Viernes', '14:00:00', '15:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (51, 1, 21, 4, 'Viernes', '15:00:00', '16:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (52, 1, 21, 4, 'Viernes', '16:00:00', '17:00:00', 'B', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (53, 1, 11, 1, 'Viernes', '18:00:00', '19:00:00', 'G', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (54, 1, 11, 1, 'Viernes', '19:00:00', '20:00:00', 'G', '2026-2', 'Foto 1000891938.jpg y duplicada 1000891938(1).jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (55, 2, 2, 5, 'Lunes', '09:00:00', '10:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (56, 2, 2, 5, 'Lunes', '10:00:00', '11:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (57, 2, 2, 5, 'Lunes', '11:00:00', '12:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (58, 2, 19, 13, 'Lunes', '14:00:00', '15:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (59, 2, 19, 13, 'Lunes', '15:00:00', '16:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (60, 2, 4, 26, 'Lunes', '16:00:00', '17:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (61, 2, 4, 26, 'Lunes', '17:00:00', '18:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (62, 2, 4, 26, 'Lunes', '18:00:00', '19:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (63, 2, 30, 31, 'Martes', '06:00:00', '07:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (64, 2, 30, 31, 'Martes', '07:00:00', '08:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (65, 2, 18, NULL, 'Martes', '10:00:00', '11:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', 'Docente no visible en fuente');
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (66, 2, 18, NULL, 'Martes', '11:00:00', '12:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', 'Docente no visible en fuente');
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (67, 2, 15, 3, 'Martes', '14:00:00', '15:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (68, 2, 15, 3, 'Martes', '15:00:00', '16:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (69, 2, 32, 14, 'Martes', '16:00:00', '17:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (70, 2, 32, 14, 'Martes', '17:00:00', '18:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (71, 2, 6, 7, 'Miercoles', '06:00:00', '07:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (72, 2, 6, 7, 'Miercoles', '07:00:00', '08:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (73, 2, 5, 14, 'Miercoles', '08:00:00', '09:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (74, 2, 5, 14, 'Miercoles', '09:00:00', '10:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (75, 2, 5, 14, 'Miercoles', '10:00:00', '11:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (76, 2, 5, 14, 'Miercoles', '11:00:00', '12:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (77, 2, 17, 15, 'Miercoles', '12:00:00', '13:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (78, 2, 17, 15, 'Miercoles', '13:00:00', '14:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (79, 2, 15, 24, 'Miercoles', '14:00:00', '15:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (80, 2, 15, 24, 'Miercoles', '15:00:00', '16:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (81, 2, 4, 10, 'Miercoles', '16:00:00', '17:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (82, 2, 4, 10, 'Miercoles', '17:00:00', '18:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (83, 2, 4, 10, 'Miercoles', '18:00:00', '19:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (84, 2, 32, 13, 'Jueves', '06:00:00', '07:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (85, 2, 32, 13, 'Jueves', '07:00:00', '08:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (86, 2, 22, 4, 'Jueves', '08:00:00', '09:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (87, 2, 22, 4, 'Jueves', '09:00:00', '10:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (88, 2, 23, 20, 'Jueves', '10:00:00', '11:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (89, 2, 23, 20, 'Jueves', '11:00:00', '12:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (90, 2, 1, 28, 'Jueves', '12:00:00', '13:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (91, 2, 1, 28, 'Jueves', '13:00:00', '14:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (92, 2, 1, 6, 'Jueves', '14:00:00', '15:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (93, 2, 1, 6, 'Jueves', '15:00:00', '16:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (94, 2, 6, 7, 'Jueves', '16:00:00', '17:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (95, 2, 6, 7, 'Jueves', '17:00:00', '18:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (96, 2, 32, 13, 'Viernes', '06:00:00', '07:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (97, 2, 32, 13, 'Viernes', '07:00:00', '08:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (98, 2, 23, 12, 'Viernes', '08:00:00', '09:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (99, 2, 23, 12, 'Viernes', '09:00:00', '10:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (100, 2, 23, 12, 'Viernes', '10:00:00', '11:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (101, 2, 23, 12, 'Viernes', '11:00:00', '12:00:00', 'B', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (102, 2, 19, 28, 'Viernes', '12:00:00', '13:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (103, 2, 19, 28, 'Viernes', '13:00:00', '14:00:00', 'C', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (104, 2, 19, 13, 'Viernes', '14:00:00', '15:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (105, 2, 19, 13, 'Viernes', '15:00:00', '16:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (106, 2, 18, 28, 'Viernes', '16:00:00', '17:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (107, 2, 18, 28, 'Viernes', '17:00:00', '18:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (108, 2, 7, 19, 'Sabado', '08:00:00', '09:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (109, 2, 7, 19, 'Sabado', '09:00:00', '10:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (110, 2, 7, 19, 'Sabado', '10:00:00', '11:00:00', 'A', '2026-2', 'Foto 1000891937.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (111, 5, 2, 5, 'Lunes', '06:00:00', '07:00:00', 'A', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (112, 5, 2, 5, 'Lunes', '07:00:00', '08:00:00', 'A', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (113, 5, 2, 5, 'Lunes', '08:00:00', '09:00:00', 'A', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (114, 5, 12, 31, 'Lunes', '12:00:00', '13:00:00', 'A', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (115, 5, 12, 31, 'Lunes', '13:00:00', '14:00:00', 'A', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (116, 5, 2, 5, 'Lunes', '14:00:00', '15:00:00', 'D', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (117, 5, 2, 5, 'Lunes', '15:00:00', '16:00:00', 'D', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (118, 5, 2, 5, 'Lunes', '16:00:00', '17:00:00', 'D', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (119, 5, 29, 25, 'Lunes', '17:00:00', '18:00:00', 'C', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (120, 5, 29, 25, 'Lunes', '18:00:00', '19:00:00', 'C', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (121, 5, 29, 25, 'Lunes', '19:00:00', '20:00:00', 'C', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (122, 5, 2, 5, 'Martes', '06:00:00', '07:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (123, 5, 2, 5, 'Martes', '07:00:00', '08:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (124, 5, 2, 5, 'Martes', '08:00:00', '09:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (125, 5, 25, 7, 'Martes', '10:00:00', '11:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (126, 5, 25, 7, 'Martes', '11:00:00', '12:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (127, 5, 12, 31, 'Martes', '12:00:00', '13:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (128, 5, 12, 31, 'Martes', '13:00:00', '14:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (129, 5, 19, 13, 'Martes', '14:00:00', '15:00:00', 'A', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (130, 5, 19, 13, 'Martes', '15:00:00', '16:00:00', 'A', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (131, 5, 4, 18, 'Martes', '17:00:00', '18:00:00', 'C', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (132, 5, 4, 18, 'Martes', '18:00:00', '19:00:00', 'C', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (133, 5, 4, 18, 'Martes', '19:00:00', '20:00:00', 'C', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (134, 5, 28, 23, 'Miercoles', '06:00:00', '07:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (135, 5, 28, 23, 'Miercoles', '07:00:00', '08:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (136, 5, 17, 16, 'Miercoles', '10:00:00', '11:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (137, 5, 17, 16, 'Miercoles', '11:00:00', '12:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (138, 5, 12, 27, 'Miercoles', '12:00:00', '13:00:00', 'E', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (139, 5, 12, 27, 'Miercoles', '13:00:00', '14:00:00', 'E', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (140, 5, 11, 2, 'Miercoles', '16:00:00', '17:00:00', 'E', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (141, 5, 11, 2, 'Miercoles', '17:00:00', '18:00:00', 'E', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (142, 5, 16, 27, 'Jueves', '07:00:00', '08:00:00', 'A', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (143, 5, 16, 27, 'Jueves', '08:00:00', '09:00:00', 'A', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (144, 5, 16, 16, 'Jueves', '09:00:00', '10:00:00', 'C', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (145, 5, 16, 16, 'Jueves', '10:00:00', '11:00:00', 'C', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (146, 5, 16, 25, 'Jueves', '11:00:00', '12:00:00', 'E', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (147, 5, 16, 25, 'Jueves', '12:00:00', '13:00:00', 'E', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (148, 5, 29, NULL, 'Jueves', '14:00:00', '15:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', 'Docente no visible en fuente');
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (149, 5, 29, NULL, 'Jueves', '15:00:00', '16:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', 'Docente no visible en fuente');
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (150, 5, 29, NULL, 'Jueves', '16:00:00', '17:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', 'Docente no visible en fuente');
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (151, 5, 24, 31, 'Jueves', '17:00:00', '18:00:00', 'F', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (152, 5, 24, 31, 'Jueves', '18:00:00', '19:00:00', 'F', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (153, 5, 24, 31, 'Jueves', '19:00:00', '20:00:00', 'F', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (154, 5, 16, 16, 'Viernes', '07:00:00', '08:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (155, 5, 16, 16, 'Viernes', '08:00:00', '09:00:00', 'B', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (156, 5, 16, 25, 'Viernes', '09:00:00', '10:00:00', 'D', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (157, 5, 16, 25, 'Viernes', '10:00:00', '11:00:00', 'D', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (158, 5, 16, 25, 'Viernes', '11:00:00', '12:00:00', 'F', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (159, 5, 16, 25, 'Viernes', '12:00:00', '13:00:00', 'F', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (160, 5, 9, 12, 'Viernes', '14:00:00', '15:00:00', 'D', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (161, 5, 9, 12, 'Viernes', '15:00:00', '16:00:00', 'D', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (162, 5, 9, 12, 'Viernes', '16:00:00', '17:00:00', 'D', '2026-2', 'Foto 1000891945.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (163, 6, 26, 9, 'Lunes', '06:00:00', '07:00:00', 'D', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (164, 6, 26, 9, 'Lunes', '07:00:00', '08:00:00', 'D', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (165, 6, 26, 9, 'Lunes', '08:00:00', '09:00:00', 'D', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (166, 6, 26, 28, 'Lunes', '09:00:00', '10:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (167, 6, 26, 28, 'Lunes', '10:00:00', '11:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (168, 6, 26, 28, 'Lunes', '11:00:00', '12:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (169, 6, 18, 28, 'Lunes', '14:00:00', '15:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (170, 6, 18, 28, 'Lunes', '15:00:00', '16:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (171, 6, 26, 1, 'Martes', '06:00:00', '07:00:00', 'E', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (172, 6, 26, 1, 'Martes', '07:00:00', '08:00:00', 'E', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (173, 6, 26, 1, 'Martes', '08:00:00', '09:00:00', 'E', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (174, 6, 26, 20, 'Martes', '09:00:00', '10:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (175, 6, 26, 20, 'Martes', '10:00:00', '11:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (176, 6, 26, 20, 'Martes', '11:00:00', '12:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (177, 6, 9, 30, 'Martes', '14:00:00', '15:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (178, 6, 9, 30, 'Martes', '15:00:00', '16:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (179, 6, 9, 30, 'Martes', '16:00:00', '17:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (180, 6, 24, 31, 'Martes', '17:00:00', '18:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (181, 6, 24, 31, 'Martes', '18:00:00', '19:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (182, 6, 24, 31, 'Martes', '19:00:00', '20:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (183, 6, 22, 14, 'Miercoles', '06:00:00', '07:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (184, 6, 22, 14, 'Miercoles', '07:00:00', '08:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (185, 6, 26, 28, 'Miercoles', '09:00:00', '10:00:00', 'C', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (186, 6, 26, 28, 'Miercoles', '10:00:00', '11:00:00', 'C', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (187, 6, 26, 28, 'Miercoles', '11:00:00', '12:00:00', 'C', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (188, 6, 25, 7, 'Miercoles', '12:00:00', '13:00:00', 'D', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (189, 6, 25, 7, 'Miercoles', '13:00:00', '14:00:00', 'D', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (190, 6, 9, 6, 'Miercoles', '14:00:00', '15:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (191, 6, 9, 6, 'Miercoles', '15:00:00', '16:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (192, 6, 9, 6, 'Miercoles', '16:00:00', '17:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (193, 6, 20, 4, 'Miercoles', '17:00:00', '18:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (194, 6, 20, 4, 'Miercoles', '18:00:00', '19:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (195, 6, 20, 4, 'Miercoles', '19:00:00', '20:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (196, 6, 24, 11, 'Jueves', '06:00:00', '07:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (197, 6, 24, 11, 'Jueves', '07:00:00', '08:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (198, 6, 24, 11, 'Jueves', '08:00:00', '09:00:00', 'A', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (199, 6, 24, 31, 'Jueves', '09:00:00', '10:00:00', 'C', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (200, 6, 24, 31, 'Jueves', '10:00:00', '11:00:00', 'C', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (201, 6, 24, 31, 'Jueves', '11:00:00', '12:00:00', 'C', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (202, 6, 11, 1, 'Jueves', '16:00:00', '17:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (203, 6, 11, 1, 'Jueves', '17:00:00', '18:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (204, 6, 11, 15, 'Jueves', '18:00:00', '19:00:00', 'C', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (205, 6, 11, 15, 'Jueves', '19:00:00', '20:00:00', 'C', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (206, 6, 24, 11, 'Viernes', '06:00:00', '07:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (207, 6, 24, 11, 'Viernes', '07:00:00', '08:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (208, 6, 24, 11, 'Viernes', '08:00:00', '09:00:00', 'B', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (209, 6, 24, 11, 'Viernes', '09:00:00', '10:00:00', 'D', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (210, 6, 24, 11, 'Viernes', '10:00:00', '11:00:00', 'D', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (211, 6, 24, 11, 'Viernes', '11:00:00', '12:00:00', 'D', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (212, 6, 11, 29, 'Viernes', '14:00:00', '15:00:00', 'D', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (213, 6, 11, 29, 'Viernes', '15:00:00', '16:00:00', 'D', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (214, 6, 11, 2, 'Viernes', '16:00:00', '17:00:00', 'E', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (215, 6, 11, 2, 'Viernes', '17:00:00', '18:00:00', 'E', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (216, 6, 24, 11, 'Sabado', '09:00:00', '10:00:00', 'E', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (217, 6, 24, 11, 'Sabado', '10:00:00', '11:00:00', 'E', '2026-2', 'Foto 1000891944.jpg', NULL);
INSERT INTO academico.horarios (id, espacio_id, asignatura_id, docente_id, dia, hora_inicio, hora_fin, grupo, periodo, fuente, observaciones) VALUES (218, 6, 24, 11, 'Sabado', '11:00:00', '12:00:00', 'E', '2026-2', 'Foto 1000891944.jpg', NULL);


--
-- Data for Name: bloques; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.bloques (gid, codigo, nombre, descripcion, num_pisos, area_m2, fecha_actualizacion, geom) VALUES (1, 'B1', 'Bloque A - Ingenierías', 'Aulas y laboratorios', 4, 4800.00, '2026-11-15 15:57:04.795519', '0106000020A124000001000000010300000001000000050000000000008034B1524100000000F9C840410000008048B1524100000000F9C840410000008048B152410000000017C940410000008034B152410000000017C940410000008034B1524100000000F9C84041');
INSERT INTO cartografia.bloques (gid, codigo, nombre, descripcion, num_pisos, area_m2, fecha_actualizacion, geom) VALUES (2, 'B2', 'Bloque B - Biblioteca', 'Biblioteca central', 3, 5600.00, '2026-11-15 15:57:04.795519', '0106000020A12400000100000001030000000100000005000000000000005AB1524100000000F9C84041000000006EB1524100000000F9C84041000000006EB15241000000001CC94041000000005AB15241000000001CC94041000000005AB1524100000000F9C84041');


--
-- Data for Name: campus_real; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.campus_real (id, oid_, name, folderpath, symbolid, altmode, base, clamped, extruded, snippet, popupinfo, shape_leng, shape_area, geom) VALUES (1, 0, 'TamañoCampusUP', 'TamañoCampusUP.kml', 0, 0, 0.00000000000, -1, 0, NULL, NULL, 0.01354195872, 0.00000919035, '01030000A0A12400000100000016000000D36A5166CD38534115351BCEA01C42410000000000000000E60A79BBB238534179DE9D5B7D1C424100000000000000009078AAAEB0385341FD3D39E37A1C4241000000000000000030AF15719C38534181643525641C424100000000000000001F13435697385341A3A2027A831C4241000000000000000091A7BC4296385341B8123345A51C424100000000000000009D163B858C385341B6EDC0D6CA1C42410000000000000000A983BB598538534166288FF7FB1C4241000000000000000014D52185753853410DDE0D3E211D42410000000000000000C72CD7D9733853416A5E308F371D42410000000000000000F62B800C753853419C431A094B1D42410000000000000000A78BE7DD72385341970B01F25F1D424100000000000000001E86D2F170385341CCE38EEE741D42410000000000000000A015777174385341B08555887E1D42410000000000000000A90A2D907F3853412A223445891D42410000000000000000240AA97B8B385341D43585ED861D424100000000000000009C6756EAA03853419DAC9D1F6E1D4241000000000000000085AD25C1A7385341A5EF5488571D42410000000000000000C93C4E93B53853417BB058F8171D42410000000000000000B54B4C7AB3385341302A7183131D42410000000000000000C34CBC8FB73853419D15BA960A1D42410000000000000000D36A5166CD38534115351BCEA01C42410000000000000000');


--
-- Data for Name: deportes_real; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.deportes_real (id, nombre, tipo, estado, area, geom) VALUES (3, 'Canchas tenis naranja', 'esenario deportivo', 'Bueno', 775.80396430008, '0106000020A1240000010000000103000000010000000600000064EA970FB738534196FD11168A1C42413B4071E6B2385341026A9BC58E1C4241CA477EF4B63853417EA127E6A01C4241DA82AE04BB385341F60526DC9D1C424173F0DE4EB738534133EBE696891C424164EA970FB738534196FD11168A1C4241');
INSERT INTO cartografia.deportes_real (id, nombre, tipo, estado, area, geom) VALUES (2, 'Cancha futbol', 'esenario deportivo', 'Bueno', 15083.43439502514, '0106000020A1240000010000000103000000010000002B0000000AE20E0198385341A3795ACECC1C42415CAB7F2B9838534153B2024DCD1C42415A1CC68696385341E6341E3FD41C4241B93E5F56993853414292A98BD61C42413C37E52F983853419BBEB581DB1C42419C6D46F4963853415C1ADC77E01C42417D14E4E295385341ED978443E51C424187CD47929438534140B8A1B8EA1C42417D1555549438534196744483EF1C4241EEC2FBD49438534195BDB44AF51C4241B0F5E6A9953853411C2A0314FA1C424171170CBE96385341A7F3DC33FE1C4241CC252D6499385341E5F53425031D4241E11965F49B3853411447589C051D42419EB5AFC39E38534142632AEB061D42415E4CF5BCA1385341C6FF0E3C071D42418B6BDB36A43853416975B1E6051D424149C397C5A6385341E39C8093031D424173ED6214A93853414818BF99FF1C4241C2AF8AF8AA3853416C1855A7F81C42415A4ADF1BAD38534182FA2CE1F01C42410C4BDD14AF38534159B8EFF0E81C42418C19147BB0385341A3374EF8E41C4241182CAF74B23853414B3E8303DF1C4241FFC27043B4385341A9EAC33DD71C4241B6E46769B53853415EA7D8A0D01C4241CCA3B5B9B6385341AB92022ECA1C4241A15C06A6B53853416686BE8AC71C4241EF6E8B92B4385341BB8DA090C51C424167AC20D3B3385341A8AD3AEFC11C4241A38D212BB2385341C4B6F44EBE1C42417CE9D382B0385341AD9DF5B0B91C4241E234CAC5AE385341D9D85C65B61C4241A1214A9FAC385341CF8AB6EDB31C424112D60851A93853415D43EE4AB21C4241A96B9618A6385341C296C7CDB21C42413EAC77F3A3385341255DE2CBB41C42413DF7F0F8A1385341FCEE81C7B71C42413D0AE0FE9F385341B937B73FBC1C424100B5F7989E3853415EDD1136C11C424192D055099D3853417BA0C9FDC71C42414D0F40FB9A385341D1A46A18D01C42410AE20E0198385341A3795ACECC1C4241');
INSERT INTO cartografia.deportes_real (id, nombre, tipo, estado, area, geom) VALUES (4, 'Salon de baile', 'esenario deportivo', 'bueno', 109.22604527883, '0106000020A12400000100000001030000000100000005000000D9251A0BA7385341D2EAFA2B921C42410690BFE2A93853410548B53C8F1C4241C258A6E0A8385341B7D7E7748B1C42415E080915A6385341527F4F4C8E1C4241D9251A0BA7385341D2EAFA2B921C4241');
INSERT INTO cartografia.deportes_real (id, nombre, tipo, estado, area, geom) VALUES (5, 'Piscina', 'esenario deportivo', 'bueno', 1427.23234963603, '0106000020A124000001000000010300000001000000090000006E5ABEE97038534120F254F3DD1D424158630E067E38534113611955D11D4241DBA7BD447B3853418DFB2E47C71D424187F237477838534190B5959FCA1D4241F9458CAA773853413894AEBAC71D42412AC7E0C46F3853417F5A92A2CF1D42419762183971385341AEA07C45D51D4241A7E01A626F3853417E2A9F55D61D42416E5ABEE97038534120F254F3DD1D4241');
INSERT INTO cartografia.deportes_real (id, nombre, tipo, estado, area, geom) VALUES (6, 'Cancha tenis azul', 'esenario deportivo', 'buena', 720.92798773013, '0106000020A12400000100000001030000000100000005000000AB374DE5B13853411766D453A31C424167998F57B6385341C638F197A01C42418B225784B238534101CB73C58E1C4241AF7A4AFEAD3853410BDD1D2E931C4241AB374DE5B13853411766D453A31C4241');
INSERT INTO cartografia.deportes_real (id, nombre, tipo, estado, area, geom) VALUES (7, 'Cancha Basquetball', 'esenario deportivo', 'bueno', 1179.97576354258, '0106000020A12400000100000001030000000100000005000000BBE0E5AEAB385341807C00BDAE1C42410AAB4233B23853411FCB5A81A81C42411321E038AE3853417C96E4EB951C4241D61851C8A7385341A3DCC8539A1C4241BBE0E5AEAB385341807C00BDAE1C4241');
INSERT INTO cartografia.deportes_real (id, nombre, tipo, estado, area, geom) VALUES (1, 'Canchas microfutbol', 'esenario deportivo', 'Bueno', 1214.84677719278, '0106000020A12400000200000001030000000100000004000000B3605A66A73853410DD3C9F4981C424197A4746AA73853417F830F0C991C4241BDCA3F93AD38534160EFA15F941C4241B3605A66A73853410DD3C9F4981C4241010300000001000000090000003C235C79A6385341E65F02E5951C42418042DC4B9F3853417EB01A5F9C1C4241F5CA3FDEA238534123960034AD1C4241FD7CA308A338534107495F88AD1C4241397E420CAA3853414969C760A81C42410E5E52F6AA385341FDA1FB29AD1C424197A4746AA73853417F830F0C991C4241D7B3AC38A7385341D644D531991C42413C235C79A6385341E65F02E5951C4241');


--
-- Data for Name: deportes_real_backup; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.deportes_real_backup (id, nombre, tipo, estado, area, geom) VALUES (1, 'Canchas microfutbol', 'esenario deportivo', 'Bueno', 1214.84677719278, '0103000020A1240000010000000A000000FD7CA308A338534107495F88AD1C4241F5CA3FDEA238534123960034AD1C42418042DC4B9F3853417EB01A5F9C1C42413C235C79A6385341E65F02E5951C4241D7B3AC38A7385341D644D531991C4241BDCA3F93AD38534160EFA15F941C4241B3605A66A73853410DD3C9F4981C42410E5E52F6AA385341FDA1FB29AD1C4241397E420CAA3853414969C760A81C4241FD7CA308A338534107495F88AD1C4241');
INSERT INTO cartografia.deportes_real_backup (id, nombre, tipo, estado, area, geom) VALUES (3, 'Canchas tenis naranja', 'esenario deportivo', 'Bueno', 775.80396430008, '0103000020A1240000010000000600000064EA970FB738534196FD11168A1C42413B4071E6B2385341026A9BC58E1C4241CA477EF4B63853417EA127E6A01C4241DA82AE04BB385341F60526DC9D1C424173F0DE4EB738534133EBE696891C424164EA970FB738534196FD11168A1C4241');
INSERT INTO cartografia.deportes_real_backup (id, nombre, tipo, estado, area, geom) VALUES (2, 'Cancha futbol', 'esenario deportivo', 'Bueno', 15083.43439502514, '0103000020A1240000010000002B0000000AE20E0198385341A3795ACECC1C42415CAB7F2B9838534153B2024DCD1C42415A1CC68696385341E6341E3FD41C4241B93E5F56993853414292A98BD61C42413C37E52F983853419BBEB581DB1C42419C6D46F4963853415C1ADC77E01C42417D14E4E295385341ED978443E51C424187CD47929438534140B8A1B8EA1C42417D1555549438534196744483EF1C4241EEC2FBD49438534195BDB44AF51C4241B0F5E6A9953853411C2A0314FA1C424171170CBE96385341A7F3DC33FE1C4241CC252D6499385341E5F53425031D4241E11965F49B3853411447589C051D42419EB5AFC39E38534142632AEB061D42415E4CF5BCA1385341C6FF0E3C071D42418B6BDB36A43853416975B1E6051D424149C397C5A6385341E39C8093031D424173ED6214A93853414818BF99FF1C4241C2AF8AF8AA3853416C1855A7F81C42415A4ADF1BAD38534182FA2CE1F01C42410C4BDD14AF38534159B8EFF0E81C42418C19147BB0385341A3374EF8E41C4241182CAF74B23853414B3E8303DF1C4241FFC27043B4385341A9EAC33DD71C4241B6E46769B53853415EA7D8A0D01C4241CCA3B5B9B6385341AB92022ECA1C4241A15C06A6B53853416686BE8AC71C4241EF6E8B92B4385341BB8DA090C51C424167AC20D3B3385341A8AD3AEFC11C4241A38D212BB2385341C4B6F44EBE1C42417CE9D382B0385341AD9DF5B0B91C4241E234CAC5AE385341D9D85C65B61C4241A1214A9FAC385341CF8AB6EDB31C424112D60851A93853415D43EE4AB21C4241A96B9618A6385341C296C7CDB21C42413EAC77F3A3385341255DE2CBB41C42413DF7F0F8A1385341FCEE81C7B71C42413D0AE0FE9F385341B937B73FBC1C424100B5F7989E3853415EDD1136C11C424192D055099D3853417BA0C9FDC71C42414D0F40FB9A385341D1A46A18D01C42410AE20E0198385341A3795ACECC1C4241');
INSERT INTO cartografia.deportes_real_backup (id, nombre, tipo, estado, area, geom) VALUES (4, 'Salon de baile', 'esenario deportivo', 'bueno', 109.22604527883, '0103000020A12400000100000005000000D9251A0BA7385341D2EAFA2B921C42410690BFE2A93853410548B53C8F1C4241C258A6E0A8385341B7D7E7748B1C42415E080915A6385341527F4F4C8E1C4241D9251A0BA7385341D2EAFA2B921C4241');
INSERT INTO cartografia.deportes_real_backup (id, nombre, tipo, estado, area, geom) VALUES (5, 'Piscina', 'esenario deportivo', 'bueno', 1427.23234963603, '0103000020A124000001000000090000006E5ABEE97038534120F254F3DD1D424158630E067E38534113611955D11D4241DBA7BD447B3853418DFB2E47C71D424187F237477838534190B5959FCA1D4241F9458CAA773853413894AEBAC71D42412AC7E0C46F3853417F5A92A2CF1D42419762183971385341AEA07C45D51D4241A7E01A626F3853417E2A9F55D61D42416E5ABEE97038534120F254F3DD1D4241');
INSERT INTO cartografia.deportes_real_backup (id, nombre, tipo, estado, area, geom) VALUES (6, 'Cancha tenis azul', 'esenario deportivo', 'buena', 720.92798773013, '0103000020A12400000100000005000000AB374DE5B13853411766D453A31C424167998F57B6385341C638F197A01C42418B225784B238534101CB73C58E1C4241AF7A4AFEAD3853410BDD1D2E931C4241AB374DE5B13853411766D453A31C4241');
INSERT INTO cartografia.deportes_real_backup (id, nombre, tipo, estado, area, geom) VALUES (7, 'Cancha Basquetball', 'esenario deportivo', 'bueno', 1179.97576354258, '0103000020A12400000100000005000000BBE0E5AEAB385341807C00BDAE1C42410AAB4233B23853411FCB5A81A81C42411321E038AE3853417C96E4EB951C4241D61851C8A7385341A3DCC8539A1C4241BBE0E5AEAB385341807C00BDAE1C4241');


--
-- Data for Name: edificios; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--



--
-- Data for Name: edificios_real; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (1, 'GN', 'Academico', 2, 'Educacion', 'Bueno', 'Area Deportiva', 1414.75370285637, '0106000020A1240000010000000103000000010000000A000000347869449A38534188A08955801C424197B728BA9F385341DB9C57A4871C42414BB915B7A038534132696F0F851C4241CF122DB5A1385341E420AD3E861C4241854C870CA6385341F4F437F8751C4241CAA0A1DBA438534135697A96741C4241F1ABC040A5385341D8098565731C4241047692B19F3853413DC617E46B1C42414E6518779A385341C9308C22801C4241347869449A38534188A08955801C4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (2, 'GN', 'Academico', 2, 'Educacion', 'Bueno', 'Area Academica y Deportiva', 916.08252603731, '0106000020A12400000200000001030000000100000004000000949ECA869E385341304D4DF18B1C42414506EA869E385341868ECA568C1C424130981F9B9E385341EE7F9F3F8C1C4241949ECA869E385341304D4DF18B1C42410103000000010000000D00000030981F9B9E385341EE7F9F3F8C1C4241967CB2969F3853410548B708901C4241246750FDA538534118AFA221891C4241E8735741A63853413CB2C6518A1C4241FC7B617AAA3853413551D768851C4241836353F2A9385341404C8F08831C424104F80C2EAD3853415A2A26737F1C4241991353FDAA3853418F316744771C424126FFC707A73853416B1CB1A57B1C4241821A8BB1A7385341A50352A07D1C424168035D32A4385341AFFD34DF811C4241903C1220A5385341091351C6841C424130981F9B9E385341EE7F9F3F8C1C4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (3, 'SB', 'Academico', 3, 'ingenieria', 'Bueno', 'ninguna', 2070.16002031465, '0106000020A1240000010000000103000000010000000E000000EB53EEE9BC385341EF8FDE7BB71C424108449B09BE3853419AD8F7DFB71C42411467E497BC385341EB01B9ADBF1C42410E9159E2C138534105B8E6BFC31C42410D2E361DC9385341DE689821A41C4241FF77C533C6385341A9A92150A01C4241F00944DCC638534122A809329E1C4241D0B3F134C5385341E089F4BF9C1C4241A84827BFC4385341AF51F9BB9E1C42410819894AC3385341C9F8D0279D1C42418D85144EC23853418AE4C341A11C4241D563323FC138534186681878A01C42418620B9FABC385341A3604C16B71C4241EB53EEE9BC385341EF8FDE7BB71C4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (4, 'FP', 'Academico', 3, 'Educacion', 'Bueno', 'ninguna', 789.36246085668, '0106000020A1240000010000000103000000010000000E00000055914A6DB5385341DA2DAC2EDD1C424109C2B490B138534134087CE2ED1C42411FC837CEB2385341A904F608EF1C4241E3BBBD22B3385341FCC943DEEE1C42419A049F88B53853417AEE512BF11C424157FC11D2B838534108301B47E31C4241860222E9B7385341807D3820E21C4241F62FF878B938534140EAA601DC1C424144836391B7385341BBF7D2E2D71C42412E83087FB63853418E73068BD91C424114547017B538534154E1E60DD91C424143185D6FB4385341FB35C086DC1C4241F1FF8697B53853418B4E2E04DD1C424155914A6DB5385341DA2DAC2EDD1C4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (5, 'EDUARDO VILLAMIZAR LAMUS', 'Administrativo', 2, 'na', 'Bueno', 'Registro y Control', 401.24896875618, '0106000020A12400000200000001030000000100000005000000FE9C46B0B8385341FBD05717B81C4241761DB00EBC385341F92FCFECAB1C42413BC75714B93853411E76E223A81C42415392AF9FB53853419C09220FB31C4241FE9C46B0B8385341FBD05717B81C42410103000000010000000400000096886870B83853411ADAFEFDB81C4241FCD41DEFB83853412240857EB81C4241FE9C46B0B8385341FBD05717B81C424196886870B83853411ADAFEFDB81C4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (6, 'PLANTA DE LACTEOS', NULL, 0, NULL, NULL, NULL, 807.89150238747, '0106000020A1240000010000000103000000010000000A000000CB45A861B5385341A61731E8FB1C42413683834CB538534139454BE8FB1C4241E330012AB138534196A2F0A1F71C42414A846542B03853410B7C85C6FA1C42411A746D2FAF38534188C14673FA1C424173D9B910AC38534109FFDED3091D4241EE0C60E0AE3853412BBAB34A0C1D424187D5BF06B03853413B8E1400071D4241A925E8ABB2385341A98FF7CD081D4241CB45A861B5385341A61731E8FB1C4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (7, 'ANTONIO JOSE BENTANCOURT', NULL, 0, NULL, NULL, NULL, 438.68060806603, '0106000020A1240000010000000103000000010000000A000000699242DFA738534172B15E8A191D4241BFC18C82AB385341C8AE53A91C1D4241143A7993AC38534102891561161D4241C9F13314AC3853417571660F151D4241DCC72B65AD3853413D054CC2101D4241957661F9AD3853415BD9BA6A111D4241EE0C60E0AE3853412BBAB34A0C1D424173D9B910AC38534109FFDED3091D424115F5045EA8385341F0912E35191D4241699242DFA738534172B15E8A191D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (8, 'EDUARDO CANAL', NULL, 0, NULL, NULL, NULL, 187.77009047484, '0106000020A12400000100000001030000000100000006000000E55DEA8FAF3853413166C8EF201D42413CAB98B6B0385341FE55E2A21C1D424140684944AC385341E72EB433181D4241BFC18C82AB385341C8AE53A91C1D4241138C0490AF385341D9705B44211D4241E55DEA8FAF3853413166C8EF201D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (9, 'BIBLIOTECA', 'Area de estudio', 3, 'na', 'BUENO', 'ninguna', 2086.16579145193, '0106000020A12400000100000001030000000100000005000000ADEEE1C3A43853411D0AA2A7331D42413776259BAA38534160A80E77201D42415DF8376CA138534141E901A0131D42411E61C0C09A38534165534C57241D4241ADEEE1C3A43853411D0AA2A7331D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (10, 'ADMINISTRATIVO', 'administrativo', 2, 'na', 'bueno', 'ninguna', 1151.96088035506, '0106000020A1240000010000000103000000010000000C000000FA3219EF9E385341E988478D0A1D42413D490D469E3853413003ACE20A1D42419D9D2F49933853410FF3F675081D4241D6F78DF692385341589849BD0E1D4241DC84F95B95385341C604C28D0F1D4241EED94D5D95385341A9A539D9131D424166A8F0D9963853417CF0AB01141D424109B32CD897385341F80551A7151D42415F469E2D98385341A335CA75181D42418365D6FA9B3853419037886C1A1D4241011E37899E385341AEA754F1161D4241FA3219EF9E385341E988478D0A1D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (11, 'ANFITEATRO', 'laboratorio', 1, 'Salud', 'bueno', 'ninguna', 300.14994330997, '0106000020A12400000200000001030000000100000004000000240410B998385341B07A1B7CB81C4241E943F0929838534165DDE7DFB81C4241175D44B99838534105934125B91C4241240410B998385341B07A1B7CB81C424101030000000100000009000000E943F0929838534165DDE7DFB81C424159DD15E796385341E1EAC2D9B51C42415AF00E14963853417CD8142DB71C4241C813A100953853412056405DB51C424167C760DC92385341E70E3D2ABA1C424178044A2F94385341A2910C24BC1C4241B1C9AB5C9338534102B3AAC9BE1C4241881FC02E95385341D54D96C0C11C4241E943F0929838534165DDE7DFB81C4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (12, 'INVERNADERO', 'invernadero', 1, 'biologia', 'regular', 'ninnguna', 542.42090921944, '0106000020A1240000010000000103000000010000000600000038C26EF5903853418DA6DC69FC1C424148502DF590385341E5066D96FB1C42418D4EA858913853411C20E06EE71C424176B8DC0A8E38534132ABAD48E71C4241ECC8F9D18D3853419D6ABF6DFC1C424138C26EF5903853418DA6DC69FC1C4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (13, 'MF', 'Academico', 2, 'ingenieria', 'bueno', 'ninguna', 1156.17017906264, '0106000020A1240000010000000103000000010000000A00000055F4E6DE81385341E8C07C4A121D424179DCD5F581385341C6017012181D424122BAF21D83385341EF8A9465181D42411F33103483385341BC5DEF881B1D42411BC0E8F6813853411011788A1B1D42414BD8C37782385341F6850EFB211D424130FF65A28B3853417B57FBF1201D4241A08CC5338B38534162CCEB16111D4241267B3009823853410865484A121D424155F4E6DE81385341E8C07C4A121D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (14, 'ER', 'academico', 2, 'ingenieria', 'bueno', 'ninguna', 1823.59319873620, '0106000020A1240000010000000103000000010000000F000000F716F4C68F38534136F7D2D32B1D4241C8E0D9F38D3853419DFE288F251D4241726FEEAE87385341A43C22082C1D42416BC5E3938138534104F79A2E311D4241D844ADD4803853418B1D5B362E1D4241396540607C385341EC9C5887321D4241182C703B7A38534158D42C83351D424184FF4C2E7738534159B29053391D424164885A2D783853412D3DCE9D3D1D4241E19C6895793853415F7983973F1D4241253259E77A3853412FDDDD6D3E1D42413A414EA67B385341A614AE92401D42414FB1BF3F82385341A46C02EF391D4241FB057ED18B385341495EC678301D4241F716F4C68F38534136F7D2D32B1D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (15, 'CD', 'academico', 2, 'educacion', 'bueno', 'ninguna', 1039.64026648784, '0106000020A1240000010000000103000000010000000900000024E4664691385341EE161112351D4241153F829D90385341B22A52E6351D4241CA6EE8AC8A385341701E738B3B1D424126C9413081385341448E4BD7441D424148C3BF2D83385341503B54704B1D4241A8C041CC873853419233FC75461D4241A26D0EEC8B385341ACE01DFB411D42410027CD2E93385341016A7DD53B1D424124E4664691385341EE161112351D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (16, 'LAB', 'laboratorios', 0, 'ingenieria', 'bueno', 'ninguna', 620.74555142829, '0106000020A1240000010000000103000000010000000B0000003217C3A77C3853411D636BA04C1D4241A1B519D27C3853414E8C80CA4C1D4241F86E5B797D38534149930EAD461D4241F254BE2A7A385341AFEA43E2431D42410103EF9A77385341AFE16CBD421D4241767DF3077738534165B8E20B461D4241B160CD5E76385341A72EB40C461D4241F2F1904F75385341A4106DC8511D4241570F700779385341C0071F16531D4241C0301799793853415678317C4B1D42413217C3A77C3853411D636BA04C1D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (17, 'RG', NULL, 0, NULL, NULL, NULL, 806.90906673858, '0106000020A12400000100000001030000000100000008000000CEF8A1D37E38534122DF3970601D4241B06B253D7F38534171D790C65F1D42414F8EA30E80385341BFF9A07E591D42419A9A92417C3853413FB1BF06581D42413F80F5407C385341225D4D0B561D4241F2F1904F75385341A4106DC8511D4241102EC41375385341F41F20835D1D4241CEF8A1D37E38534122DF3970601D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (18, 'VB', 'administrativo', 2, 'ingenieria', 'bueno', 'ninguna', 573.74004969408, '0106000020A12400000100000001030000000100000006000000AD74F3057D385341D8C801AE6B1D42419067321B7D38534166A77A026C1D42419720A5AC7D38534167FF66BF631D42411630B1A875385341DB57947B601D4241F156750275385341B0EEC4E6691D4241AD74F3057D385341D8C801AE6B1D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (19, 'JG', 'academico', 2, 'biologia', 'bueno', 'ninguna', 1046.69150696423, '0106000020A1240000010000000103000000010000000B00000050BC68CF8338534153814C8A771D4241E76780E483385341F7CAE85F771D4241C3EEF7568038534120194C3C761D4241C118825680385341375BB6BF741D424190EEF6EE7E385341A375E06C741D424115393B6A77385341977E7350721D42418F001E16773853413EFD71CD731D42413D425F6F76385341E84BC3917B1D42417604C49D7E3853416FFD3D547F1D424186767653833853414EA148F5801D424150BC68CF8338534153814C8A771D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (20, 'BIENESTAR UNIVERSITARIO', 'academico', 3, 'na', 'bueno', 'ninguna', 368.22742662858, '0106000020A12400000100000001030000000100000006000000B489573E963853410F4199C83F1D4241BDDAF8E9953853417D142872401D4241C247D9E1903853416FFF95C1451D42415B903FCA92385341C64C02854C1D42416D8B54BD973853411B98418A471D4241B489573E963853410F4199C83F1D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (21, 'EC', 'academico', 2, 'fisica', 'bueno', 'ninguna', 1089.43307550438, '0106000020A12400000100000001030000000100000008000000D14C82AC963853417AEE12274E1D4241A54B690396385341FDEB2D524E1D42414D7008328C3853413D93921F571D424185235769873853417C11B26E5C1D42417F12CD3C893853419AAC5EDB631D4241896F2C3D913853413C87168F5B1D4241AB7DC2EB9738534121A950EB541D4241D14C82AC963853417AEE12274E1D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (22, 'FJ', 'academico y laboratorios', 3, 'ingenieria y salud', 'BUENO', 'ninguna', 2242.43242815416, '0106000020A12400000100000001030000000100000014000000BA004F228E3853410FBE3953771D4241BF91E4618E38534190C2C7D1771D4241C847EE519438534198C77D5B701D4241DBA6248C96385341CEF5FE326E1D42417B4106E196385341EB5C4F306F1D42413EB2D67F9B385341AB6BB0336B1D4241A28D1B009B385341EAA16B65681D42411CC56AA69C385341932D3792661D4241FE097B379E385341E3DD896A641D42414D7427619E3853418E38E36E621D4241B6F0F0A19D3853414077A3765F1D42419D5CB43A9C38534176B18621601D424138824E519B385341DE580E7E5D1D42411F88082C99385341C4D94CFD5E1D4241AE6AF01798385341CEACBC075B1D4241CACB7DEA9038534138AE1FAC611D4241E69046CD8B3853414C75F125671D424101990AA28C3853416E4463706B1D42415AC854BA8B385341553C65406E1D4241BA004F228E3853410FBE3953771D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (23, 'CASA ALMACEN', 'almacenaje', 1, 'na', 'regular', 'ninguna', 600.79459515167, '0106000020A1240000010000000103000000010000000B000000EEE314B4A5385341BCD54C434C1D424158A11B02A8385341555B3CCF451D4241155A0DABA8385341D2CE4425451D4241F60BCA65AA3853411DEFF001411D4241A34547A2AB385341956BACDA3E1D424183A3EB59AE385341510B8611381D42410ECA30C9AB38534112A683F3331D4241970085D5A7385341843D84603E1D424119588B87A5385341683ADEFE441D4241DC0908A3A33853415EB645C94A1D4241EEE314B4A5385341BCD54C434C1D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (24, 'CASA ALMACEN', 'almacenaje', 1, 'na', 'regular', 'ninguna', 190.59045834540, '0106000020A1240000010000000103000000010000000600000084727A30AD38534192FFE972331D4241918880ABAF385341C8D7DDBF351D4241E688B93AB13853414CE1D9A52D1D42413C8E07FFAE3853410A7004042B1D4241475B6D30AD385341287AA048331D424184727A30AD38534192FFE972331D4241');
INSERT INTO cartografia.edificios_real (id, nombre, tipo, num_pisos, facultad, estado, observ, area, geom) VALUES (25, 'Caimiup', 'educativo', 2, 'na', 'bueno', 'centro educativo de niños', 511.04915853962, '0106000020A1240000010000000103000000010000000500000089E728A67A3853412BB5364D301D4241F19B533180385341444F0BE62A1D424148A309917D3853417AA59960211D42417DCDED4D783853414424F986271D424189E728A67A3853412BB5364D301D4241');


--
-- Data for Name: espacios; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.espacios (gid, bloque_id, codigo, nombre, tipo, piso, capacidad, area_m2, fecha_actualizacion, geom) VALUES (1, 1, 'A-101', 'Aula 101', 'aula', 1, 40, 300.00, '2026-11-15 15:57:04.797103', '0106000020A12400000100000001030000000100000005000000000000C035B1524100000080FBC84041000000C03AB1524100000080FBC84041000000C03AB152410000000003C94041000000C035B152410000000003C94041000000C035B1524100000080FBC84041');
INSERT INTO cartografia.espacios (gid, bloque_id, codigo, nombre, tipo, piso, capacidad, area_m2, fecha_actualizacion, geom) VALUES (2, 1, 'A-LAB1', 'Laboratorio de Sistemas', 'laboratorio', 1, 30, 500.00, '2026-11-15 15:57:04.797103', '0106000020A12400000100000001030000000100000005000000000000003CB1524100000080FBC840410000004042B1524100000080FBC840410000004042B152410000008005C94041000000003CB152410000008005C94041000000003CB1524100000080FBC84041');
INSERT INTO cartografia.espacios (gid, bloque_id, codigo, nombre, tipo, piso, capacidad, area_m2, fecha_actualizacion, geom) VALUES (3, 2, 'B-SALA', 'Sala de lectura', 'biblioteca', 1, 120, 2475.00, '2026-11-15 15:57:04.797103', '0106000020A12400000100000001030000000100000005000000000000405BB1524100000080FBC840410000000069B1524100000080FBC840410000000069B152410000000012C94041000000405BB152410000000012C94041000000405BB1524100000080FBC84041');


--
-- Data for Name: limite_campus; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.limite_campus (gid, nombre, area_m2, geom) VALUES (1, 'Campus Principal', 120000.00, '0106000020A124000001000000010300000001000000050000000000000028B1524100000000E0C84041000000008CB1524100000000E0C84041000000008CB152410000000076C940410000000028B152410000000076C940410000000028B1524100000000E0C84041');


--
-- Data for Name: puntos_interes; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.puntos_interes (gid, nombre, categoria, descripcion, fecha_actualizacion, geom) VALUES (1, 'Entrada principal', 'acceso', 'Portería norte', '2026-11-15 15:57:04.801778', '0101000020A12400000000000028B15241000000002BC94041');
INSERT INTO cartografia.puntos_interes (gid, nombre, categoria, descripcion, fecha_actualizacion, geom) VALUES (2, 'Parqueadero 1', 'parqueadero', 'Zona de motos y carros', '2026-11-15 15:57:04.801778', '0101000020A1240000000000804DB152410000000030C94041');
INSERT INTO cartografia.puntos_interes (gid, nombre, categoria, descripcion, fecha_actualizacion, geom) VALUES (3, 'Punto de emergencia', 'emergencia', 'Botiquín y punto de encuentro', '2026-11-15 15:57:04.801778', '0101000020A12400000000008052B152410000000026C94041');


--
-- Data for Name: puntosint_real; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (1, 'Entrada_vehicular', 'entrada', 'entrada vehicular y peatonal por via nacional', '0101000020A1240000E5DB32F0B338534188E75074151D4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (2, 'Entrada_peatonal', 'entrada', 'entrada peatonal y salida vehicular', '0101000020A124000062687493B13853413CAE08367C1C4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (3, 'Cafeteria_b', 'cafeteria', 'cafeteria sobre la via peatonal', '0101000020A1240000CF2CF3D3B93853415A044532D21C4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (4, 'Gym calistenia', 'punto deportivo', 'gym de calistenia', '0101000020A1240000673B79248D3853411DC39517541D4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (5, 'Media torta', 'esenario', 'esenadorio donde se realizan eventos', '0101000020A1240000D92143438B385341C95755D44B1D4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (6, 'Cafeteria nueva', 'cafeteria', 'cafeteria nueva', '0101000020A12400002D8AF8129338534139EE34E8231D4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (7, 'Mesas estudio fj', 'mesas', 'mesas cubiertas para estudio', '0101000020A124000004B12D2291385341BC86C6085E1D4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (8, 'construccion', 'construccion', 'construccion de un nuevo parqueadero', '0101000020A1240000A083B0249B38534148FFF4D1381D4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (9, 'parqueadero bienestar', 'parqueadero', 'parqueadero de motos frente a bienestar', '0101000020A1240000AEC68EB89338534104B573F73E1D4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (10, 'construccion mf', 'construccion', 'construccion de nuevas escaleras y baños mf', '0101000020A124000066B7BF15883853416A628E13241D4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (11, 'parqueadero vehicular', 'parqueadero', 'parqueadero vehicular cerca al sb', '0101000020A1240000B644DC50BE38534126391E20C71C4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (12, 'parqueadero bicicletas', 'parqueadero', 'parqueadero de bicicletas', '0101000020A1240000256025D0AD3853412CB6D208801C4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (13, 'parqueadero vehicular', 'parqueadero', 'parqueadero cerca al jg y facultad ingenieria', '0101000020A1240000ED6AEEFF7F385341A6231133691D4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (14, 'parqueadero canchas', 'parqueadero', 'parqueadero cerca a la canchas', '0101000020A1240000620C2026A03853416A736A61AA1C4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (15, 'mini parque', 'parque', 'parque con bancas', '0101000020A12400005ECB06F2BA3853418273A403921C4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (16, 'Fuente jg', 'fuente', 'fuente en el bloque jg', '0101000020A124000036DD498E84385341CAB67680721D4241');
INSERT INTO cartografia.puntosint_real (id, nombre, categoria, descripc, geom) VALUES (17, 'parqueadero jg', 'parqueadero', 'parqueadero jg', '0101000020A1240000DA7EF03B8738534164E84D037D1D4241');


--
-- Data for Name: salones_real; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.salones_real (id, nomenclatu, nombre, bloque, edificio, piso, tipo, capacidad, area_m2, geom) VALUES (1, 'MF106-2', 'MF102-2', 'MF', 'MARCO FIDEL SUAREZ', 1, 'AULA INFORMATICA', 17, 26.487243, '0103000020A12400000100000005000000F8B1BE2D8B3853415B85BD1A111D424156FDFEFD89385341BDD6BD50111D4241EA3A9B0E8A385341DE1246EF131D42419871C4468B385341D64925F8131D4241F8B1BE2D8B3853415B85BD1A111D4241');
INSERT INTO cartografia.salones_real (id, nomenclatu, nombre, bloque, edificio, piso, tipo, capacidad, area_m2, geom) VALUES (2, 'MF107', 'MF107', 'MF', 'MARCO FIDEL SUAREZ', 1, 'AULA INFORMATICA', 18, 41.435075, '0103000020A124000001000000050000004422B54A893853411624085D111D4241274AE5DF87385341A227839F111D424180550EFD87385341413F444A151D42410C5AC25289385341C9D7A831151D42414422B54A893853411624085D111D4241');
INSERT INTO cartografia.salones_real (id, nomenclatu, nombre, bloque, edificio, piso, tipo, capacidad, area_m2, geom) VALUES (3, 'MF106-1', 'MF106-1', 'MF', 'MARCO FIDEL SUAREZ', 1, 'AULA INFORMATICA', 16, 25.434661, '0103000020A124000001000000050000008F23DF488B3853416690B804141D4241677327198A385341F18119EB131D4241EB0375108A38534186EC3581161D4241064B44558B3853418A77DD9A161D42418F23DF488B3853416690B804141D4241');
INSERT INTO cartografia.salones_real (id, nomenclatu, nombre, bloque, edificio, piso, tipo, capacidad, area_m2, geom) VALUES (4, 'MF108', 'MF108', 'MF', 'MARCO FIDEL SUAREZ', 1, 'AULA INFORMATICA', 15, 32.936684, '0103000020A1240000010000000500000034047FF087385341093D3057141D4241845F3ED38738534148721C97111D4241BC5F6F68863853412EDD35D1111D424131C0B85F863853410C623A91141D424134047FF087385341093D3057141D4241');
INSERT INTO cartografia.salones_real (id, nomenclatu, nombre, bloque, edificio, piso, tipo, capacidad, area_m2, geom) VALUES (5, 'MF109', 'MF109', 'MF', 'MARCO FIDEL SUAREZ', 1, 'AULA INFORMATICA', 20, 27.066477, '0103000020A124000001000000060000005883F163863853412D76DA88141D4241896000608638534156DAD0C8111D42411FE95C458538534108D0C0D0111D4241A7541C1F85385341924FDEA9141D424192CD191F85385341162A03C3141D42415883F163863853412D76DA88141D4241');
INSERT INTO cartografia.salones_real (id, nomenclatu, nombre, bloque, edificio, piso, tipo, capacidad, area_m2, geom) VALUES (6, 'MF110', 'MF110', 'MF', 'MARCO FIDEL SUAREZ', 1, 'AULA INFORMATICA', 20, 28.186057, '0103000020A12400000100000005000000D7B9E21A85385341ABD99FBA141D42415DD52541853853418B7F5DC8111D4241CFBE4AFC83385341EEB00C24121D424179ED8FF383385341CE4BF90D151D4241D7B9E21A85385341ABD99FBA141D4241');
INSERT INTO cartografia.salones_real (id, nomenclatu, nombre, bloque, edificio, piso, tipo, capacidad, area_m2, geom) VALUES (7, 'MF111', 'MF111', 'MF', 'MARCO FIDEL SUAREZ', 3, 'LABORATORIO', 38, 62.229339, '0103000020A1240000010000000500000001116BEB8338534128E80524121D42411998BBE881385341B6CE687F121D424121935BE881385341683EE13A161D4241974904EB833853415D4A8B22161D424101116BEB8338534128E80524121D4241');


--
-- Data for Name: senderos_real; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (1, 'Principal', 'concreto', 'bueno', 400.61, '0102000020A1240000F6000000A0018545B1385341EF060FB97F1C4241935257B2B13853419C901CFF7F1C424102D2891EB23853415413E248801C42417142148AB2385341C7F05996801C42412973EEF4B238534192427EE7801C4241E640105FB3385341ADDA483C811C4241639671C8B3385341F043B394811C4241126D0A31B438534181C2B6F0811C4241A3CDD298B438534166544C50821C4241A6D0C2FFB438534105B26CB3821C4241269FD265B5385341B54E101A831C42414473FACAB53853414F592F84831C4241CA98322FB6385341CCBCC1F1831C4241C36D7392B6385341D620BF62841C42410C63B5F4B63853417EEA1ED7841C4241F6FCF055B7385341D13CD84E851C4241C1D31EB6B738534190F9E1C9851C424141943715B8385341DDC13248861C424162003473B8385341F6F6C0C9861C4241B4EF0CD0B8385341EABA824E871C42410150BB2BB938534160F16DD6871C4241CA253886B938534159407861881C4241D88C7CDFB9385341FA1097EF881C4241BFB88137BA3853415A90BF80891C424165F5408EBA38534154B0E6148A1C42417DA7B3E3BA385341672801AC8A1C4241154DD337BB385341817603468B1C4241097E998ABB385341F4DFE1E28B1C424183ECFFDBBB385341487290828C1C42417D65002CBC385341300403258D1C424132D1947ABC38534176362DCA8D1C4241AEFED798BC385341B1DBDE4D8E1C4241FC9BF8B5BC385341B42492D28E1C4241AE7DF4D1BC385341022F3D588F1C4241218EC9ECBC385341AB05D6DE8F1C4241ADCD7506BD38534105A25266901C4241C452F71EBD38534174ECA8EE901C4241184A4C36BD38534121BDCE77911C4241BFF6724CBD385341C1DCB901921C424152B26961BD3853415705608C921C424114ED2E75BD385341F7E2B617931C4241002EC187BD3853418C14B4A3931C4241F7121F99BD3853419C2C4D30941C4241CB5047A9BD38534114B277BD941C424168B338B8BD3853410421294B951C4241D91DF2C5BD38534177EB56D9951C42416B8A72D2BD385341357AF667961C4241BA0AB9DDBD385341862DFDF6961C4241C4C7C4E7BD385341075E6086971C4241F90195F0BD385341755D1516981C42414A1129F8BD3853416E7711A6981C4241396580FEBD3853414BF24936991C4241D7849A03BE385341DF0FB4C6991C4241DD0E7707BE385341500E45579A1C4241A9B9150ABE385341DD28F2E79A1C42414853760BBE385341AD98B0789B1C424178C1980BBE3853419C9575099C1C4241AB017D0ABE3853410A57369A9C1C424101292308BE385341A614E82A9D1C424156648B04BE385341400780BB9D1C424127F8B5FFBD3853419569F34B9E1C4241AA40A3F9BD385341157937DC9E1C4241A9B153F2BD385341BD76416C9F1C424195D6C7E9BD385341DAA706FC9F1C4241655200E0BD385341DC567C8BA01C424193DFFDD4BD3853411BD4971AA11C42411450C1C8BD385341AC764EA9A11C42416D4D60BBBD3853410D4C5FBDA21C424128DAA0ABBD385341F4B6F1D0A31C4241CA228499BD385341002DF1E3A41C4241F2800B85BD385341C62E49F6A51C42414B7B386EBD3853415349E507A71C42415AC50C55BD385341BB17B118A81C4241753F8A39BD38534196449828A91C424190F6B21BBD385341888B8637AA1C4241192489FBBC385341C2BA6745AB1C4241D42D0FD9BC38534184B42752AC1C42419FA547B4BC3853419F70B25DAD1C42415349358DBC385341EEFDF367AE1C42417F02DB63BC385341D883D870AF1C424142E63B38BC385341C8434C78B01C4241F9345B0ABC385341A49A3B7EB11C42411C5A3CDABB38534148029382B21C4241E0EBE2A7BB385341FA123F85B31C424185F65A7EB9385341AFE4B888BF1C424124C65367B73853418B911899CB1C42411DC8D806B7385341E41080CECD1C4241C93F8BA1B6385341FBA19000D01C4241E8AA7237B638534102B5202FD21C4241F4E196C8B53853417BFC065AD41C42418B170055B53853413F701A81D61C4241DFD7B6DCB43853418A5032A4D81C42410108C45FB4385341FF2826C3DA1C42414FE530DEB3385341A5D3CDDDDC1C4241B1040758B3385341DA7B01F4DE1C4241F15150CDB238534150A19905E11C4241F80E173EB2385341EE1A6F12E31C42410C7AED22B238534119D99DE6E31C42412D9DE905B2385341A82AD4B9E41C42413DB70DE7B138534115B7018CE51C42419B2B5CC6B1385341593A165DE61C42410682D7A3B13853412B86012DE71C42416366827FB13853414683B3FBE71C424180A85F59B1385341A4321CC9E81C4241ED3B7231B1385341B8AE2B95E91C4241B837BD07B1385341AE2CD25FEA1C424130D643DCB0385341A7FDFF28EB1C4241A77409AFB0385341E28FA5F0EB1C42412F931180B03853410070B3B6EC1C424151D45F4FB03853412D4A1A7BED1C4241CCFCF71CB038534152EBCA3DEE1C424141F3DDE8AF3853414442B6FEEE1C4241F4BF15B3AF385341EA60CDBDEF1C42416C8CA37BAF385341677D017BF01C42412CA38B42AF38534145F34336F11C4241536FD207AF3853418B4486EFF11C4241557C7CCBAE385341E71ABAA6F21C42418F758E8DAE385341C448D15BF31C4241FA250D4EAE38534165CABD0EF41C4241BD77FD0CAE385341F9C671BFF41C4241DA7364CAAD385341B291DF6DF51C424125ACE7A0AA3853411CE85D30FF1C42415C783E6BA73853412C6F1FE3081D4241E9C12C3FA7385341EB05BF7D091D4241C472C811A73853411409DA160A1D424196EE14E3A63853410E0A65AE0A1D424116B215B3A63853411BB854440B1D4241BA52CE81A638534139E19DD80B1D4241787E424FA6385341EF72356B0C1D424185FB751BA6385341237B10FC0C1D424104A86CE6A5385341F128248B0D1D4241BE792AB0A538534172CD65180E1D4241DD7DB378A53853418ADCCAA30E1D424199D80B40A5385341B6ED482D0F1D4241E4C43706A5385341CFBCD5B40F1D424125943BCBA4385341CF2A673A101D4241DBAD1B8FA4385341903EF3BD101D4241518FDC51A43853419225703F111D424141CB8213A4385341AD34D4BE111D42417F0913D4A3385341D5E8153C121D4241A5069293A3385341C3E72BB7121D4241B80A658BA33853411E7F11AD121D4241D6DF2183A338534109563FA3121D4241B927C97AA3385341BE2CB699121D4241BF855B72A3385341E4BD7690121D4241E09ED969A33853417DBE8187121D4241A0194461A3385341DADDD77E121D4241079E9B58A33853418EC57976121D424186D5E04FA33853416119686E121D4241FF6A1447A33853414377A366121D4241AF0A373EA338534142772C5F121D424110624935A338534177AB0358121D4241E81F4C2CA338534107A02951121D424128F43F23A33853410DDB9E4A121D4241EB8F251AA338534197DC6344121D42415AA5FD10A3385341951E793E121D4241B0E7C807A3385341DA14DF38121D4241190B88FEA23853410D2D9633121D4241B5C43BF5A23853419ACE9E2E121D424185CAE4EBA2385341BA5AF929121D424154D383E2A23853415B2CA625121D4241B89619D9A23853412798A521121D4241F7CCA6CFA238534174ECF71D121D4241022F2CC6A238534140719D1A121D42416276AABCA23853412E689617121D4241295D22B3A2385341830CE314121D4241EA9D94A9A23853411A938312121D4241A2F301A0A2385341632A7810121D4241B3196B96A238534165FAC00E121D4241CDCBD08CA2385341B4245E0D121D4241E7C53383A238534170C44F0C121D424128C49479A238534149EE950B121D4241E382F46FA238534170B0300B121D424183BE5366A2385341A412200B121D42417933B35CA23853412B16640B121D4241369E1353A2385341D1B5FC0B121D424115BB7549A2385341ECE5E90C121D42415046DA3FA238534158942B0E121D4241F9FB4136A23853417CA8C10F121D4241D797AD2CA23853414E03AC11121D42416DD51D23A23853414E7FEA13121D4241E36F9319A238534191F07C16121D4241F6210F10A2385341BD246319121D4241ECA59106A238534117E39C1C121D424189B51BFDA138534176EC2920121D4241F409AEF3A13853415FFB0924121D4241BD5B49EAA1385341F6C33C28121D4241BF62EEE0A13853410DF4C12C121D424119D69DD7A13853412A339931121D4241196C58CEA13853418F22C236121D424139DA1EC5A13853413B5D3C3C121D424104D5F1BBA1385341F8770742121D42411E10D2B2A138534163012348121D4241143EC0A9A1385341ED818E4E121D42417010BDA0A1385341EF7B4955121D42419837C997A1385341AB6B535C121D4241C962E58EA13853415FC7AB63121D424101401286A138534143FF516B121D4241FD7B507DA13853419F7D4573121D424122C2A074A1385341D3A6857B121D424178BC036CA13853415ED91184121D424195137A63A1385341F36DE98C121D4241976E045BA138534182B70B96121D42410F73A352A13853414203789F121D424102C5574AA1385341C2982DA9121D4241CD062242A1385341F8B92BB3121D424121D9023AA13853414BA371BD121D4241F7DAFA31A1385341A98BFEC7121D424184A90A2AA13853418EA4D1D2121D424127E03222A13853411E1AEADD121D42416118741AA1385341291347E9121D4241CDE9CE12A138534146B1E7F4121D424112EA430BA1385341DE10CB00131D4241D3ACD303A13853414049F00C131D4241A3C37EFCA0385341B56C5619131D42410BBE45F5A03853418988FC25131D4241632929EEA03853412AA5E132131D4241E49029E7A038534132C60440131D4241877D47E0A03853417CEA644D131D4241027683D9A03853413B0C015B131D4241CBFEDDD2A03853410C21D868131D4241F19957CCA03853410A1AE976131D42412EC7F0C5A0385341DFE33285131D4241D003AABFA0385341E466B493131D4241B0CA83B9A038534127876CA2131D42412B947EB3A038534191245AB1131D424115D69AADA0385341EE1A7CC0131D4241BA03D9A7A03853410E42D1CF131D4241C68D39A2A0385341D46D58DF131D424148E2BC9CA0385341506E10EF131D4241AC6C6397A0385341D80FF8FE131D42419E952D92A03853411A1B0E0F141D42411FC31B8DA03853413F55511F141D424166582E88A0385341F67FC02F141D4241E9B56583A038534190595A40141D42414639C27EA0385341209D1D51141D42414D3D447AA03853418A020962141D4241E819EC75A0385341A43E1B73141D42411D24BA71A03853414A035384141D42412BFDE1889F3853416B92C5A9161D42413879D0A49E385341CE1612D7181D424199C296C59D385341359E0E0C1B1D42415CA645EB9C38534149A290481D1D4241F892ED159C385341C20B6D8C1F1D42410C979E459B385341B03578D7211D42413860687A9A385341BAF08529241D4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (2, 'subida_entrada_vehicular', 'concreto', 'bueno', 39.98, '0102000020A12400000300000019878185B038534161B6459AEC1C424138593D61B3385341E6097DCAF41C4241D1FC012CB63853410E33AF11FD1C4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (3, 'escalera_administrativo', 'concreto', 'bueno', 34.91, '0102000020A1240000090000006EDA8A1DA7385341711D47170A1D424140528C06A63853412D8CD4250A1D42415E61B3EFA43853410EFAF53C0A1D42413E2211D9A3385341DFFBA95C0A1D4241FDABB6C2A2385341D09FEE840A1D42415011B5ACA13853418F6DC1B50A1D42417D5F1D97A038534178661FEF0A1D4241449D00829F385341BE0505310B1D4241E1C96F6D9E385341A3406E7B0B1D4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (4, 'entrada_adminstrativo', 'concreto', 'bueno', 21.94, '0102000020A124000006000000915FC477993853414706E08F241D4241D6F776AA99385341BA0AE367221D424189579FD8993853414916543E201D42412B593A029A38534111E458131E1D4241AE2645279A385341074817E71B1D4241A139BD479A385341602CB5B9191D4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (5, 'subida sb', 'concreto', 'bueno', 23.14, '0102000020A1240000A800000053DC0835BE3853417369F80C9C1C42417D9CB337BE385341671320FC9B1C4241C8F3833ABE385341D5F25FEB9B1C424198AA793DBE385341D752B9DA9B1C42416A869440BE3853418F7C2DCA9B1C4241DF49D443BE38534110B7BDB99B1C4241BDB43847BE3853413D476BA99B1C4241F583C14ABE385341BB6F37999B1C4241AD716E4EBE385341CD7023899B1C42413B353F52BE385341448830799B1C424134833356BE38534163F15F699B1C4241710D4B5ABE385341C4E4B2599B1C42410B83855EBE38534143982A4A9B1C42417190E262BE385341EA3EC83A9B1C42415FDF6167BE385341CF088D2B9B1C4241F416036CBE38534105237A1C9B1C4241A8DBC570BE38534182B7900D9B1C424162CFA975BE38534109EDD1FE9A1C42417691AE7ABE38534110E73EF09A1C4241B3BED37FBE385341AFC5D8E19A1C424161F11885BE38534183A5A0D39A1C424153C17D8ABE3853419E9F97C59A1C4241EEC30190BE38534170C9BEB79A1C42412B8CA495BE385341AE3417AA9A1C42419DAA659BBE3853413EEFA19C9A1C42418DAD44A1BE3853412A03608F9A1C4241E72041A7BE3853417F7652829A1C42415C8E5AADBE385341404B7A759A1C4241587D90B3BE385341527FD8689A1C42411B73E2B9BE385341680C6E5C9A1C4241B4F24FC0BE385341EBE73B509A1C4241187DD8C6BE385341F00243449A1C42411E917BCDBE3853411E4A84389A1C424197AB38D4BE3853419CA5002D9A1C424151470FDBBE38534106F9B8219A1C42411DDDFEE1BE3853415223AE169A1C4241E4E306E9BE385341C8FEE00B9A1C4241A7D026F0BE385341E76052019A1C424191165EF7BE3853415E1A03F7991C42410427ACFEBE385341F8F6F3EC991C424196711006BF3853418ABD25E3991C42412B648A0DBF385341E72F99D9991C4241FC6A1915BF385341D10A4FD0991C42419FF0BC1CBF385341E80548C7991C4241165E7424BF3853419CD384BE991C4241D81A3F2CBF385341242106B6991C4241E08C1C34BF3853416996CCAD991C4241B9180C3CBF385341FFD5D8A5991C424184210D44BF385341177D2B9E991C424107091F4CBF3853417123C596991C4241C52F4154BF385341535BA68F991C4241F2F4725CBF3853417AB1CF88991C424198B6B364BF38534114AD4182991C424194D1026DBF385341B3CFFC7B991C4241A6A15F75BF3853413F950176991C42418181C97DBF385341F7735070991C4241D8CA3F86BF3853415CDCE96A991C424166D6C18EBF3853412E39CE65991C4241FEFB4E97BF38534167EFFD60991C42419492E69FBF3853412D5E795C991C42415AF087A8BF385341CEDE4058991C4241AF6A32B1BF385341B6C45454991C42414B56E5B9BF3853416F5DB550991C42413A07A0C2BF38534193F0624D991C4241EFD061CBBF385341CEBF5D4A991C424154062AD4BF385341D106A647991C4241CDF9F7DCBF38534156FB3B45991C424153FDCAE5BF38534117CD1F43991C42417A62A2EEBF385341C7A55141991C42417B7A7DF7BF38534116A9D13F991C42414B965B00C0385341ACF49F3E991C42419E063C09C038534121A0BC3D991C4241011C1E12C038534106BD273D991C4241DC26011BC0385341D656E13C991C42418477E423C03853410273E93C991C42414A5EC72CC0385341EC10403D991C4241842BA935C0385341E129E53D991C4241A42F893EC038534124B1D83E991C42413ABB6647C0385341E4931A40991C4241081F4150C03853414AB9AA41991C42410DAC1759C03853416D028943991C42419BB3E961C0385341624AB545991C42415487B66AC038534134662F48991C424145797D73C0385341EB24F74A991C4241F0DB3D7CC0385341944F0C4E991C42415802F784C03853413EA96E51991C42410F40A88DC038534107EF1D55991C424142E95096C038534117D81959991C4241CA52F09EC0385341AE15625D991C424135D285A7C03853412853F661991C4241D4BD10B0C03853410036D666991C4241CE6C90B8C0385341DC5D016C991C4241243704C1C038534193647771991C4241C1756BC9C038534130DE3777991C42418882C5D1C03853410359427D991C42416AB811DAC0385341A25D9683991C42415B734FE2C0385341F66E338A991C424179107EEAC0385341460A1991991C424105EE9CF2C03853413BA74698991C42417D6BABFAC0385341F5B7BB9F991C42419EE9A802C138534109A977A7991C42417ACA940AC138534197E179AF991C424179716E12C138534152C3C1B7991C42417043351AC138534187AA4EC0991C4241A9A6E821C138534137EE1FC9991C4241EA028829C138534114E034D2991C424188C11231C13853419BCC8CDB991C42416D4D8838C13853411BFB26E5991C42412713E83FC1385341C5AD02EF991C4241F6803147C1385341BB211FF9991C4241CE06644EC1385341238F7B039A1C42416A167F55C13853412B29170E9A1C42415823825CC1385341271EF1189A1C4241FAA26C63C1385341969708249A1C42419C0C3E6AC13853413BBA5C2F9A1C42417AD9F570C138534126A6EC3A9A1C4241CA849377C1385341CA76B7469A1C4241C28B167EC13853411043BC529A1C4241AE6D7E84C1385341671DFA5E9A1C4241ECABCA8AC1385341D213706B9A1C4241FFC9FA90C138534104301D789A1C42419B4D0E97C13853416B7700859A1C42419FBE049DC138534146EB18929A1C424132A7DDA2C1385341BA88659F9A1C4241BC9398A8C1385341E648E5AC9A1C4241FA1235AEC1385341F42097BA9A1C424102B6B2B3C138534131027AC89A1C4241471011B9C138534121DA8CD69A1C4241AFB74FBEC13853419392CEE49A1C424190446EC3C1385341B7113EF39A1C4241B2516CC8C1385341373ADA019B1C42416C7C49CDC138534145EBA1109B1C4241956405D2C1385341BD00941F9B1C42419BAC9FD6C13853412F53AF2E9B1C424183F917DBC138534100B8F23D9B1C4241F3F26DDFC13853417C015D4D9B1C42413543A1E3C1385341EBFEEC5C9B1C42414497B1E7C1385341B27CA16C9B1C4241C99E9EEBC13853415F44797C9B1C42412B0C68EFC1385341C81C738C9B1C42418F940DF3C138534122CA8D9C9B1C4241E1EF8EF6C1385341190EC8AC9B1C4241D8D8EBF9C1385341EAA720BD9B1C4241FA0C24FDC1385341785496CD9B1C4241A14C3700C238534166CE27DE9B1C4241085B2503C238534139CED3EE9B1C42413FFEED05C2385341600A99FF9B1C424145FF9008C23853415C3776109C1C4241FA290E0BC2385341D7076A219C1C4241274D650DC2385341B72C73329C1C42418F3A960FC23853413E5590439C1C4241DFC6A011C2385341252FC0549C1C4241BEC98413C2385341AE6601669C1C4241CD1D4215C2385341C8A652779C1C4241ACA0D816C23853412599B2889C1C4241F6324818C238534152E61F9A9C1C424142B89019C2385341D93599AB9C1C42414017B21AC23853414E2E1DBD9C1C42418F39AC1BC23853417A75AACE9C1C4241DE0B7F1CC23853416CB03FE09C1C4241EB7D2A1DC23853419583DBF19C1C42417682AE1DC2385341E3927C039D1C42414D0F0B1EC2385341DE8121159D1C42414D1D401EC2385341C0F3C8269D1C42415AA84D1EC2385341948B71389D1C42416BAF331EC23853414BEC194A9D1C42418234F21DC2385341DCB8C05B9D1C4241AA3C891DC23853415E94646D9D1C4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (6, 'entrada gym olimpico', 'concreto', 'bueno', 38.89, '0102000020A1240000580000007049DC529F3853412ADD77A0931C4241655C91379F385341551FBB8E931C4241C34F6F1C9F38534154370D7C931C42415B3F78019F385341C4986F68931C42419E43AEE69E385341E0C9E353931C42417B7113CC9E38534168636B3E931C42413CDAA9B19E38534182100828931C4241598B73979E3853418E8EBB10931C4241478E727D9E38534112AD87F8921C42415DE8A8639E3853418C4D6EDF921C4241A09A184A9E3853414F6371C5921C4241A2A1C3309E3853415EF392AA921C42415BF5AB179E3853414214D58E921C4241F988D3FE9D385341E2ED3972921C4241CA4A3CE69D38534157B9C354921C4241FF23E8CD9D385341BFC07436921C42419BF8D8B59D385341105F4F17921C424144A7109E9D385341EAFF55F7911C42411C0991869D385341681F8BD6911C42419EF15B6F9D385341EC49F1B4911C42417D2E73589D385341EC1B8B92911C42417A87D8419D385341C1415B6F911C42414ABE8D2B9D3853417077644B911C4241658E94159D3853417088A926911C4241F3ACEEFF9C3853417C4F2D01911C4241A0C89DEA9C38534153B6F2DA901C42417D89A3D59C3853417AB5FCB3901C4241DE9001C19C3853410C544E8C901C42413B79B9AC9C38534176A7EA63901C424113D6CC989C3853413FD3D43A901C4241C7333D859C385341C0081011901C42417C170C729C385341F0869FE68F1C424107FF3A5F9C3853411A9A86BB8F1C4241BB60CB4C9C385341A39BC88F8F1C424160ABBE3A9C385341C3F168638F1C42410A4616299C385341400F6B368F1C42410490D3179C3853413173D2088F1C4241B3E0F7069C385341AFA8A2DA8E1C4241778784F69B3853419246DFAB8E1C424196CB7AE69B3853412DEF8B7C8E1C42411EECDBD69B3853410150AC4C8E1C4241D51FA9C79B3853417621441C8E1C42411995E3B89B385341922657EB8D1C4241C7718CAA9B385341AD2CE9B98D1C424127D3A49C9B385341240BFE878D1C4241E0CD2D8F9B3853410CA399558D1C4241CF6D28829B385341EEDEBF228D1C4241FCB595759B38534168B274EF8C1C42418DA076699B385341EF19BCBB8C1C4241A81ECC5D9B385341771A9A878C1C4241621897529B38534125C112538C1C4241B06CD8479B385341FE222A1E8C1C424155F1903D9B385341965CE4E88B1C4241D372C1339B385341BE9145B38B1C424153B46A2A9B38534134ED517D8B1C4241A26F8D219B3853414CA00D478B1C424118552A199B3853419EE27C108B1C4241900B42119B385341B5F1A3D98A1C42415F30D5099B385341B61087A28A1C42413857E4029B38534112882A6B8A1C42412F0A70FC9A38534126A592338A1C4241AFC978F69A385341F1B9C3FB891C4241680CFFF09A385341B71CC2C3891C4241493F03EC9A385341AB27928B891C424175C585E79A3853419C383853891C424143F886E39A3853419CB0B81A891C42412B2707E09A385341A9F317E2881C4241D09706DD9A38534154685AA9881C4241E78585DA9A3853416D778470881C4241462384D89A385341A88B9A37881C4241D29702D79A3853414911A1FE871C42417E0101D69A385341C5759CC5871C424153747FD59A3853417427918C871C424161FA7DD59A3853412D958353871C4241C693FCD59A385341FB2D781A871C4241A936FBD69A385341B86073E1861C424143CF79D89A385341BE9B79A8861C4241DA3F78DA9A3853418A4C8F6F861C4241C060F6DC9A38534167DFB836861C42416200F4DF9A38534112BFFAFD851C42413BE370E39A385341685459C5851C4241EEC36CE79A3853410706D98C851C42413453E7EB9A385341FD377E54851C4241F837E0F09A3853416E4B4D1C851C42414C0F57F69A3853413A9E4AE4841C42417C6C4BFC9A385341AD8A7AAC841C424115D9BC029B3853412167E174841C4241E3D4AA099B385341AD85833D841C4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (7, 'entrada fj', 'concreto', 'bueno', 46.63, '0102000020A12400001A000000655E90419E385341A3460187481D4241817861E39D385341D8BFE243491D4241D6D39B839D38534105FC95FD491D4241536746229D3853411E7A0DB44A1D4241FE4668BF9C38534144F53B674B1D424168A3085B9C385341C76514174C1D42412DC92EF59B3853410C028AC34C1D42416A20E28D9B385341843F906C4D1D4241312C2A259B38534194D31A124E1D4241028A0EBB9A38534175B41DB44E1D424137F1964F9A3853411C1A8D524F1D42417A32CBE2993853410E7F5DED4F1D42413037B374993853413BA18384501D4241E900570599385341CD82F417511D4241C4A8BE9498385341F76AA5A7511D424131ED20A79838534177EBA26E521D4241BCEC30BB98385341214AFC34531D4241D934EDD098385341D337A3FA531D4241203454E898385341497289BF541D4241593A64019938534128C5A083551D4241AA781B1C99385341000BDB46561D4241A401783899385341572E2A09571D424182C9775699385341A82A80CA571D42413BA6187699385341640DCF8A581D4241AC4F589799385341FEF6084A591D4241CB5F34BA99385341DF1B20085A1D4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (8, 'subida jg', 'concreto', 'bueno', 22.02, '0102000020A124000002000000DD44DC68873853412EDF9F115B1D4241B0E42157843853411F1C5133641D4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (9, 'bajada a fj', 'concreto', 'bueno', 31.69, '0102000020A124000003000000EB50CA508A385341A91DE15D6B1D4241ABC76BF187385341C04EEDD5621D424140F61FF484385341AE6899E5631D4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (10, 'subida fj a jg', 'concreto', 'bueno', 15.71, '0102000020A124000002000000E724EF9E8A38534100B79BB76E1D42418E4850DD863853419806D4FE701D4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (11, 'subida a ec', 'concreto', 'bueno', 25.06, '0102000020A12400000200000066CD906D9838534139EBA70B511D4241AC1D1AF997385341EEB4EF8E441D4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (12, 'bajada a canchas', 'concreto', 'bueno', 56.03, '0102000020A124000002000000A5AB1B23B8385341B76989CBC21C42418B2E5441AF385341D64B7328AD1C4241');
INSERT INTO cartografia.senderos_real (id, nombre, material, estado, long_m, geom) VALUES (13, 'sendero', 'piedra', 'regular', 245.48, '0102000020A1240000290300000461247E8F3853413C460419001D42414B2471918E385341468030950C1D4241348FB6908E3853419B4F88A00C1D42418886E28F8E3853415837D9AB0C1D4241C61AF58E8E385341155622B70C1D42416A5EEE8D8E38534100CB62C20C1D4241E565CE8C8E385341F8B599CD0C1D42419F47958B8E3853419937C6D80C1D4241F31B438A8E3853414B71E7E30C1D424134FDD7888E3853415A85FCEE0C1D4241A30754878E385341049704FA0C1D42417059B7858E38534189CAFE040D1D4241B91202848E3853413E45EA0F0D1D4241835534828E3853419C2DC61A0D1D4241BC454E808E38534153AB91250D1D42413709507E8E3853415BE74B300D1D4241A7C7397C8E385341020CF43A0D1D4241A0AA0B7A8E385341004589450D1D42418EDDC5778E38534185BF0A500D1D4241B68D68758E3853414BAA775A0D1D424134EAF3728E385341A335CF640D1D4241F22368708E3853418B93106F0D1D4241A76DC56D8E385341BBF73A790D1D4241D3FB0B6B8E385341B0974D830D1D4241BC043C688E385341C6AA478D0D1D424166C055658E3853413F6A28970D1D4241946859628E3853415711EFA00D1D4241C138475F8E38534150DD9AAA0D1D4241176E1F5C8E385341840D2BB40D1D42417547E2588E38534173E39EBD0D1D42415E0590558E385341D1A2F5C60D1D4241FBE928528E38534199912ED00D1D42411539AD4E8E38534113F848D90D1D42410D381D4B8E385341E92044E20D1D4241DD2D79478E38534133591FEB0D1D42410663C1438E38534188F0D9F30D1D42419D21F63F8E385341063973FC0D1D424134B5173C8E3853416287EA040E1D4241DC6A26388E385341F9323F0D0E1D42411E9122348E385341D89570150E1D4241F8770C308E385341CA0C7E1D0E1D4241CB70E42B8E38534165F766250E1D424165CEAA278E3853411CB82A2D0E1D4241F0E45F238E38534142B4C8340E1D4241F009041F8E3853411954403C0E1D42413794971A8E385341E10291430E1D4241E3DB1A168E385341E72EBA4A0E1D4241593A8E118E3853418249BB510E1D4241360AF20C8E3853412BC793580E1D424152A746088E385341861F435F0E1D4241AF6E8C038E38534168CDC8650E1D424179BEC3FE8D385341E64E246C0E1D4241FEF5ECF98D3853415C2555720E1D4241A17508F58D38534176D55A780E1D4241D79E16F08D3853413EE7347E0E1D424121D417EB8D38534124E6E2830E1D424100790CE68D385341046164890E1D4241EFF1F4E08D3853412EEAB88E0E1D424160A4D1DB8D3853417A17E0930E1D4241A7F6A2D68D3853413D82D9980E1D4241025069D18D38534162C7A49D0E1D4241861825CC8D3853416A8741A20E1D42411EB9D6C68D3853417666AFA60E1D42417E9B7EC18D385341480CEEAA0E1D4241152A1DBC8D3853415424FDAE0E1D424115D0B2B68D385341BE5DDCB20E1D42415FF93FB18D385341676B8BB60E1D42417D12C5AB8D385341EA030ABA0E1D4241958842A68D385341ADE157BD0E1D42416CC9B8A08D385341DEC274C00E1D42415443289B8D3853417A6960C30E1D4241236591958D385341559B1AC60E1D4241349EF48F8D3853411B22A3C80E1D42414F5E528A8D38534154CBF9CA0E1D4241B215AB848D3853416C681ECD0E1D4241F734FF7E8D385341B2CE10CF0E1D42411C2D4F798D3853415ED7D0D00E1D4241676F9B738D385341935F5ED20E1D4241736DE46D8D3853416248B9D30E1D424116992A688D385341CC76E1D40E1D424160646E628D385341C7D3D6D50E1D42419041B05C8D385341394C99D60E1D424109A3F0568D38534102D128D70E1D42414FFB2F518D385341F65685D70E1D4241FABC6E4B8D385341E2D6AED70E1D4241AE5AAD458D3853418D4DA5D70E1D42410D47EC3F8D385341B2BB68D70E1D4241BAF42B3A8D3853410A26F9D60E1D424146D66C348D385341429556D60E1D4241275EAF2E8D385341021681D50E1D4241B8FEF3288D385341E6B878D40E1D4241252A3B238D38534180923DD30E1D42416A52851D8D38534157BBCFD10E1D424149E9D2178D385341E04F2FD00E1D42413A6024128D38534185705CCE0E1D424170287A0C8D385341984157CC0E1D4241BEB2D4068D38534158EB1FCA0E1D4241A16F34018D385341EC99B6C70E1D42412CCF99FB8C3853415A7D1BC50E1D4241FE4005F68C3853418EC94EC20E1D4241413477F08C3853414AB650BF0E1D42419D17F0EA8C3853412B7F21BC0E1D4241305970E58C385341A163C1B80E1D42418166F8DF8C385341EAA630B50E1D424182AC88DA8C38534109906FB10E1D42417E9721D58C385341C8697EAD0E1D42411193C3CF8C385341AF825DA90E1D42412A0A6FCA8C385341F92C0DA50E1D4241F56624C58C38534198BE8DA00E1D4241D912E4BF8C3853411F91DF9B0E1D42417376AEBA8C385341CF0103970E1D424187F983B58C3853417D71F8910E1D4241FE0265B08C3853419644C08C0E1D4241DCF851AB8C38534112E35A870E1D424131404BA68C38534170B8C8810E1D4241223D51A18C385341A6330A7C0E1D4241CE52649C8C38534125C71F760E1D424154E384978C385341C0E809700E1D4241C44FB3928C385341B411C9690E1D42411DF8EF8D8C3853418EBE5D630E1D42413D3B3B898C385341316FC85C0E1D4241E67695848C385341BDA609560E1D4241AC07FF7F8C38534191EB214F0E1D4241ED48787B8C3853413BC711480E1D4241D99401778C3853416CC6D9400E1D424158449B728C385341F2787A390E1D424110AF456E8C385341A671F4310E1D4241542B016A8C3853416846482A0E1D42412B0ECE658C3853410F9076220E1D42413CABAC618C3853415BEA7F1A0E1D4241CC549D5D8C385341F0F364120E1D4241C15BA0598C385341424E260A0E1D4241860FB6558C3853418E9DC4010E1D42411DBEDE518C385341CA8840F90D1D424107B41A4E8C3853419AB99AF00D1D4241493C6A4A8C38534140DCD3E70D1D424162A0CD468C385341949FECDE0D1D4241432845438C385341EDB4E5D50D1D42414D1AD13F8C3853411FD0BFCC0D1D424149BB713C8C38534165A77BC30D1D4241684E27398C38534152F319BA0D1D42413615F2358C385341CA6E9BB00D1D42419B4FD2328C385341EED600A70D1D4241CE3BC82F8C3853410BEB4A9D0D1D42416316D42C8C385341926C7A930D1D42412B1AF6298C385341051F90890D1D424140802E278C385341E5C78C7F0D1D424107807D248C385341A82E71750D1D42411B4FE3218C385341A91C3E6B0D1D42415021601F8C385341135DF4600D1D4241B628F41C8C385341D7BC94560D1D424188959F1A8C3853419B0A204C0D1D4241359662188C385341A41697410D1D424150573D168C385341CFB2FA360D1D4241960330148C3853417AB24B2C0D1D4241EAC33A128C38534177EA8A210D1D42414BBF5D108C385341F930B9160D1D4241D91A990E8C385341855DD70B0D1D4241CAF9EC0C8C385341E248E6000D1D4241707D590B8C38534105CDE6F50C1D424131C5DE098C38534102C5D9EA0C1D424184EE7C088C385341FC0CC0DF0C1D4241F31434078C38534112829AD40C1D4241125204068C38534151026AC90C1D424187BDED048C385341996C2FBE0C1D4241FC6CF0038C3853419CA0EBB20C1D42412C740C038C385341BE7E9FA70C1D4241D0E441028C3853410CE84B9C0C1D4241ADCE90018C38534124BEF1900C1D4241883FF9008C3853412AE391850C1D42412F437B008C385341B1392D7A0C1D42416FE316008C385341AEA4C46E0C1D42411928CCFF8B385341640759630C1D4241F8169BFF8B3853415245EB570C1D4241E2B383FF8B3853411F427C4C0C1D4241A90086FF8B3853418FE10C410C1D42411DFDA1FF8B3853416A079E350C1D424112A7D7FF8B3853417097302A0C1D42415CFA26008C3853414575C51E0C1D4241CEF08F008C3853415D845D130C1D42413C8212018C385341EDA7F9070C1D42417DA4AE018C385341DAC29AFC0B1D42416D4B64028C385341A3B741F10B1D4241E76833038C3853415768EFE50B1D4241CEEC1B048C3853417EB6A4DA0B1D42410CC51D058C385341038362CF0B1D424190DD38068C3853412EAE29C40B1D424151206D078C3853418A17FBB80B1D42415475BA088C385341D49DD7AD0B1D4241A9C2200A8C385341EF1EC0A20B1D42416CEC9F0B8C385341CF77B5970B1D4241D2D4370D8C3853416684B88C0B1D4241185CE80E8C385341951FCA810B1D42419860B1108C3853411E23EB760B1D4241C3BE92128C3853418E671C6C0B1D424123518C148C3853412EC45E610B1D424161F09D168C385341F30EB3560B1D42414873C7188C3853416C1C1A4C0B1D4241C4AE081B8C385341B6BF94410B1D4241ED75611D8C38534161CA23370B1D4241029AD11F8C3853416E0CC82C0B1D424172EA58228C385341325482220B1D4241DE34F7248C3853414D6E53180B1D42412045AC278C3853419A253C0E0B1D424149E5772A8C3853411B433D040B1D4241A8DD592D8C385341EE8D57FA0A1D4241D3F451308C3853413ACB8BF00A1D4241A4EF5F338C38534122BEDAE60A1D4241429183368C385341B42745DD0A1D4241259BBC398C385341DCC6CBD30A1D424117CD0A3D8C38534156586FCA0A1D424145E56D408C385341989630C10A1D424134A0E5438C385341CD3910B80A1D4241CEB871478C385341C1F70EAF0A1D42416DE8114B8C385341D7832DA60A1D4241D5E6C54E8C385341F48E6C9D0A1D4241476A8D528C38534179C7CC940A1D4241732768568C38534131D94E8C0A1D424195D1555A8C385341446DF3830A1D42416B1A565E8C3853412C2ABB7B0A1D424142B268628C385341A8B3A6730A1D4241FC478D668C385341AAAAB66B0A1D42410D89C36A8C38534150ADEB630A1D42418F210B6F8C385341D856465C0A1D424144BC63738C3853418E3FC7540A1D42419802CD778C385341C8FC6E4D0A1D4241AD9C467C8C385341D5203E460A1D42415B31D0808C385341F23A353F0A1D4241436669858C38534142D754380A1D4241C9DF118A8C385341BF7E9D310A1D42412341C98E8C38534134B70F2B0A1D42415E2C8F938C3853412D03AC240A1D424112EF96588D385341A69AF0EB011D42416FDA495C8D3853416464A9DF011D4241FC28E15F8D38534173FC41D3011D4241C1935C638D385341EF57BBC6011D4241F1D5BB668D3853415B6E16BA011D4241EAACFE698D385341923954AD011D42413AD8246D8D385341B0B575A0011D4241A9192E708D38534103E17B93011D424138351A738D385341F2BB6786011D424125F1E8758D385341EE483A79011D4241F9159A788D3853415A8CF46B011D42417E6E2D7B8D3853417C8C975E011D4241D6C7A27D8D38534164512451011D424166F1F97F8D385341D7E49B43011D4241F4BC32828D3853414052FF35011D424193FE4C848D38534199A64F28011D4241BD8C48868D38534151F08D1A011D42413F4025888D3853413E3FBB0C011D424150F4E2898D38534187A4D8FE001D42418A86818B8D3853418C32E7F0001D4241E8D6008D8D385341D1FCE7E2001D4241D9C7608E8D385341EC17DCD4001D42412F3EA18F8D3853416C99C4C6001D42412F21C2908D385341C897A2B8001D42418E5AC3918D385341432A77AA001D42416DD6A4928D385341DD68439C001D4241698366938D385341386C088E001D42418D5208948D385341874DC77F001D42415A378A948D38534178268171001D4241CC27EC948D38534117113763001D4241521C2E958D385341C327EA54001D4241D50F50958D3853410E859B46001D4241B6FF51958D385341B2434C38001D4241CFEB33958D3853416E7EFD29001D424172D6F5948D3853410050B01B001D424169C497948D385341FED2650D001D4241F9BC19948D385341CE211FFFFF1C4241DCC97B938D3853418B56DDF0FF1C424140F7BD928D385341ED8AA1E2FF1C4241D053E0918D38534136D86CD4FF1C4241A5F0E2908D3853411E5740C6FF1C42414FE1C58F8D385341B61F1DB8FF1C4241D13B898E8D3853415D4904AAFF1C424196182D8D8D385341A3EAF69BFF1C42418292B18B8D3853413419F68DFF1C4241E0C6168A8D385341C6E90280FF1C424165D55C888D385341FE6F1E72FF1C42412CE083868D38534164BE4964FF1C4241BA0B8C848D38534145E68556FF1C4241F47E75828D3853419FF7D348FF1C4241176340808D3853411201353BFF1C4241C4E3EC7D8D385341C40FAA2DFF1C4241F62E7B7B8D385341522F3420FF1C4241F574EB788D385341B769D412FF1C424160E83D768D3853413AC78B05FF1C42411FBE72738D385341594E5BF8FE1C42416A2D8A708D385341B20344EBFE1C4241B66F846D8D385341F6E946DEFE1C4241C0C0616A8D385341CC0165D1FE1C42417B5E22678D385341C4499FC4FE1C42411489C6638D38534141BEF6B7FE1C4241E9824E608D38534166596CABFE1C42418690BA5C8D3853410013019FFE1C42419EF80A598D38534176E0B592FE1C4241070440558D385341B8B48B86FE1C4241B4FD59518D3853412280837AFE1C4241AC32594D8D3853417A309E6EFE1C42410CF23D498D385341D1B0DC62FE1C4241F88C08458D38534170E93F57FE1C42419956B9408D385341D0BFC84BFE1C424116A4503C8D38534181167840FE1C42418FCCCE378D38534118CD4E35FE1C4241162934338D38534124C04D2AFE1C4241A514812E8D38534115C9751FFE1C424117ECB5298D38534132BEC714FE1C4241240ED3248D3853418472440AFE1C42415EDBD81F8D385341C8B5ECFFFD1C42411FB6C71A8D3853415E54C1F5FD1C42418202A0158D3853413917C3EBFD1C4241692662108D385341D1C3F2E1FD1C424166890E0B8D385341121C51D8FD1C4241BA94A5058D3853414FDEDECEFD1C42414FB327008D38534130C59CC5FD1C4241A65195FA8C385341A7878BBCFD1C4241DBDDEEF48C385341E1D8ABB3FD1C424192C734EF8C3853413768FEAAFD1C4241F77F67E98C38534122E183A2FD1C4241B07987E38C3853412AEB3C9AFD1C4241D32895DD8C385341E0292A92FD1C4241E40291D78C385341CB3C4C8AFD1C4241C27E7BD18C38534160BFA382FD1C4241A91455CB8C385341F248317BFD1C42411D3E1EC58C385341A96CF573FD1C4241EA75D7BE8C38534177B9F06CFD1C4241173881B88C38534109BA2366FD1C4241DD011CB28C385341C4F48E5FFD1C42419B51A8AB8C385341B4EB3259FD1C4241CDA626A58C385341821C1053FD1C42410982979E8C3853416F00274DFD1C4241E964FB978C385341440C7847FD1C424108D252918C38534152B00342FD1C4241FB4C9E8A8C3853416058CA3CFD1C4241425ADE838C385341AA6BCC37FD1C4241397F137D8C385341D14C0A33FD1C42411D423E768C385341DF59842EFD1C4241F1295F6F8C38534132EC3A2AFD1C424182BE76688C38534181582E26FD1C42414B8885618C385341D1EE5E22FD1C42417B108C5A8C3853416AFACC1EFD1C4241E4E08A538C385341D8C1781BFD1C4241F083824C8C385341E6866218FD1C4241968473458C3853418E868A15FD1C4241536E5E3E8C38534106F9F012FD1C424117CD43378C385341AC119610FD1C4241462D24308C3853410AFF790EFD1C4241A11B00298C385341D0EA9C0CFD1C42414525D8218C385341D0F9FE0AFD1C424197D7AC1A8C385341FF4BA009FD1C424145C07E138C3853416EFC8008FD1C42412E6D4E0C8C3853414A21A107FD1C4241606C1C058C385341D9CB0007FD1C4241074CE9FD8B3853418008A006FD1C42416C9AB5F68B385341B2DE7E06FD1C4241DBE581EF8B38534102519D06FD1C4241A5BC4EE88B385341145DFB06FD1C424113AD1CE18B385341A6FB9807FD1C42415245ECD98B3853418E207608FD1C42416F13BED28B385341BABA9209FD1C424150A592CB8B38534132B4EE0AFD1C4241A0886AC48B3853411AF2890CFD1C4241CB4A46BD8B385341B554640EFD1C4241F07826B68B38534162B77D10FD1C4241D49F0BAF8B385341A7F0D512FD1C4241DF4BF6A78B38534132D26C15FD1C42410809E7A08B385341D6284218FD1C4241CD62DE998B38534196BC551BFD1C42412FE4DC928B385341AA50A71EFD1C42419917E38B8B38534179A33622FD1C4241E786F1848B385341B06E0326FD1C42414DBB087E8B38534135670D2AFD1C4241523D29778B3853413A3D542EFD1C4241C79453708B3853413D9CD732FD1C4241B84888698B3853410E2B9737FD1C42416ADFC7628B385341D98B923CFD1C424144DE125C8B3853412F5CC941FD1C4241CEC969558B38534106353B47FD1C4241A625CD4E8B385341C7AAE74CFD1C424174743D488B385341554DCE52FD1C4241DD37BB418B38534114A8EE58FD1C42417FF0463B8B385341F841485FFD1C4241E61DE1348B385341849DDA65FD1C4241793E8A2E8B385341DE38A56CFD1C424181CF42288B385341D28DA773FD1C42410E4D0B228B385341DE11E17AFD1C4241FB31E41B8B38534140365182FD1C4241DDF7CD158B385341FF67F789FD1C4241F816C90F8B385341F40FD391FD1C42413F06D6098B385341D692E399FD1C4241403BF5038B3853414B5128A2FD1C4241242A27FE8A385341F0A7A0AAFD1C4241A0456CF88A38534166EF4BB3FD1C4241ECFEC4F28A3853415E7C29BCFD1C4241C2C531ED8A385341AB9F38C5FD1C42414808B3E78A38534148A678CEFD1C4241163349E28A3853416ED9E8D7FD1C424127B1F4DC8A3853419C7E88E1FD1C4241CBEBB5D78A385341A7D756EBFD1C4241A64A8DD28A385341C92253F5FD1C4241AE337BCD8A385341B39A7CFFFD1C42410C0B80C88A3853419576D209FE1C424139339CC38A38534135EA5314FE1C4241CC0CD0BE8A385341FC25001FFE1C424198F61BBA8A3853410257D629FE1C42418B4D80B58A38534126A7D534FE1C4241B36CFDB08A385341173DFD3FFE1C424136AD93AC8A3853416C3C4C4BFE1C4241486643A88A385341ACC5C156FE1C424127ED0CA48A3853416AF65C62FE1C42410F95F09F8A3853414DE91C6EFE1C42413CAFEE9B8A38534128B6007AFE1C4241DF8A07988A38534108720786FE1C424117753B948A385341492F3092FE1C4241EBB88A908A385341A6FD799EFE1C42414B9FF58C8A3853414CEAE3AAFE1C4241FC6E7C898A385341F0FF6CB7FE1C4241A36C1F868A385341DD4614C4FE1C4241B8DADE828A3853410AC5D8D0FE1C42417AF9BA7F8A3853412C7EB9DDFE1C4241FD06B47C8A385341CA73B5EAFE1C42410B3FCA798A38534154A5CBF7FE1C424138DBFD768A3853413010FB04FF1C4241D0124F748A385341D3AF4212FF1C4241D51ABE718A385341D37DA11FFF1C4241FE254B6F8A385341FE71162DFF1C424130BBAC6A77385341284036DC1A1D424199560765773853415C3FCADD1A1D4241EDB2655F77385341471B90DF1A1D4241B13FC85977385341CAB087E11A1D4241226C2F5477385341EFD8B0E31A1D42411AA79B4E77385341E9680BE61A1D4241115F0D49773853411A3297E81A1D42411302854377385341120254EB1A1D4241B5FD023E773853419BA241EE1A1D424110BF873877385341B2D95FF11A1D4241B6B21333773853419669AEF41A1D4241AC44A72D77385341C8102DF81A1D42415FE04228773853410D8ADBFB1A1D42419BF0E622773853417B8CB9FF1A1D424187DF931D7738534178CBC6031B1D42419A164A1877385341C2F602081B1D424191FE0913773853417BBA6D0C1B1D42416DFFD30D7738534120BF06111B1D42416480A80877385341A3A9CD151B1D4241DBE7870377385341641BC21A1B1D4241639B72FE7638534140B2E31F1B1D4241ACFF68F976385341940832251B1D42417A786BF47638534147B5AC2A1B1D4241A6687AEF76385341D14B53301B1D4241143296EA76385341485C25361B1D4241A535BFE5763853415E73223C1B1D424135D3F5E076385341781A4A421B1D424194693ADC76385341ACD79B481B1D42417F568DD776385341CE2D174F1B1D424192F6EED2763853417D9CBB551B1D424148A55FCE7638534127A0885C1B1D4241F4BCDFC97638534117B27D631B1D4241B7966FC57638534180489A6A1B1D4241768A0FC17638534186D6DD711B1D4241DCEEBFBC7638534146CC47791B1D42414D1981B876385341E896D7801B1D4241DC5D53B476385341A7A08C881B1D4241520F37B076385341D85066901B1D4241177F2CAC76385341FE0B64981B1D424139FD33A876385341D13385A01B1D42415ED84DA4763853414A27C9A81B1D4241C05D7AA076385341B6422FB11B1D424127D9B99C76385341B3DFB6B91B1D4241E6940C997638534152555FC21B1D4241CED972957638534115F827CB1B1D424131EFEC9176385341001A10D41B1D4241D91A7B8E76385341A80A17DD1B1D4241FFA01D8B7638534140173CE61B1D42414AC4D48776385341A68A7EEF1B1D4241CCC5A0847638534173ADDDF81B1D4241F2E481817638534105C658021C1D4241905F787E763853419418EF0B1C1D4241CC71847B763853413BE79F151C1D42412556A6787638534106726A1F1C1D42416445DE757638534107F74D291C1D4241A3762C73763853415FB249331C1D4241421F91707638534152DE5C3D1C1D4241E3720C6E7638534150B386471C1D424166A39E6B763853410A68C6511C1D4241E8E047697638534180311B5C1C1D4241BC59086776385341124384661C1D42416A3AE064763853418ACE00711C1D4241A9ADCF62763853413404907B1C1D424162DCD66076385341E81231861C1D4241A0EDF55E763853411F28E3901C1D42419A062D5D76385341FE6FA59B1C1D4241AA4A7C5B763853416C1577A61C1D42414BDBE359763853411E4257B11C1D424118D8635876385341A61E45BC1C1D4241C55EFC56763853418FD23FC71C1D4241248BAD55763853415D8446D21C1D42411D77775476385341AD5958DD1C1D4241AE3A5A53763853413C7774E81C1D4241E7EB555276385341FC009AF31C1D4241EC9E6A5176385341241AC8FE1C1D4241F56598507638534142E5FD091D1D42414251DF4F763853414C843A151D1D4241256F3F4F76385341B0187D201D1D424101CCB84E7638534166C3C42B1D1D42413D724B4E7638534103A510371D1D42414F6AF74D76385341C4DD5F421D1D4241B9BABC4D76385341AA8DB14D1D1D424107689B4D7638534180D404591D1D4241C874934D76385341F4D158641D1D42419DE1A44D76385341A4A5AC6F1D1D42412BADCF4D76385341376FFF7A1D1D424126D4134E76385341604E50861D1D42414351714E76385341FD629E911D1D4241481DE84E7638534121CDE89C1D1D4241072F784F763853412EAD2EA81D1D4241577B215076385341D6236FB31D1D424122F5E350763853413E52A9BE1D1D4241588DBF5176385341035ADCC91D1D4241FB32B45276385341525D07D51D1D424123D3C15376385341F67E29E01D1D4241EE58E854763853416AE241EB1D1D424192AD275676385341EAAB4FF61D1D424162B87F5776385341820052011E1D4241B65EF058763853412606480C1E1D42410B84795A76385341B8E330171E1D4241F8091B5C7638534124C10B221E1D42412DD0D45D7638534165C7D72C1E1D42417DB4A65F76385341A22094371E1D4241D99290617638534135F83F421E1D42416045926376385341C17ADA4C1E1D42414EA4AB65763853413FD662571E1D42411086DC67763853410E3AD8611E1D424141BF246A7638534108D7396C1E1D4241AF22846C763853418EDF86761E1D42415881FA6E763853419787BE801E1D42417AAA877176385341C004E08A1E1D4241896B2B7476385341628EEA941E1D42413C90E576763853419A5DDD9E1E1D42418FE2B579763853415AADB7A81E1D4241C72A9C7C7638534179BA78B21E1D4241782F987F76385341C7C31FBC1E1D42417EB5A98276385341100AACC51E1D42411B80D0857638534138D01CCF1E1D4241DA500C8976385341415B71D81E1D4241B7E75C8C763853415CF2A8E11E1D42410303C28F76385341F9DEC2EA1E1D4241825F3B9376385341D46CBEF31E1D424164B8C89676385341FEE99AFC1E1D42414DC7699A76385341F6A657051F1D42415D441E9E76385341AAF6F30D1F1D42412FE6E5A1763853418F2E6F161F1D4241E461C0A576385341A6A6C81E1F1D42412A6BADA9763853418FB9FF261F1D424140B4ACAD7638534190C4132F1F1D4241F7EDBDB176385341A92704371F1D4241C0C7E0B5763853419945D03E1F1D4241ACEF14BA76385341EF8377461F1D42417D125ABE76385341134BF94D1F1D424198DBAFC276385341540655551F1D424124F515C776385341F5238A5C1F1D424100088CCB76385341311598631F1D4241CDBB11D0763853414F4E7E6A1F1D4241F9B6A6D476385341A6463C711F1D4241C39E4AD976385341AD78D1771F1D42414117FDDD76385341FE613D7E1F1D42416AC3BDE2763853416B837F841F1D42411B458CE776385341FC60978A1F1D4241213D68EC76385341028284901F1D4241384B51F1763853411B7146961F1D4241200E47F6763853413BBCDC9B1F1D42419B2349FB76385341B9F446A11F1D4241762857007738534154AF84A61F1D424194B87005773853413C8495AB1F1D4241EE6E950A773853411B0F79B01F1D4241A5E5C40F773853411BEF2EB51F1D424105B6FE1477385341EEC6B6B91F1D42418D78421A77385341D83C10BE1F1D4241F0C48F1F77385341B2FA3AC21F1D42412E32E62477385341F3AD36C61F1D42418D56452A77385341B60703CA1F1D4241AAC7AC2F77385341BFBC9FCD1F1D4241761A1C357738534183850CD11F1D42414EE3923A773853412B1E49D41F1D4241F8B51040773853419A4655D71F1D4241AC2595457738534174C230DA1F1D424124C51F4B773853412059DBDC1F1D42419F26B05077385341CED554DF1F1D4241E3DB4556773853417B079DE11F1D42415476E05B77385341F3C0B3E31F1D4241F6867F6177385341D7D898E51F1D42416B9E2267773853419F294CE71F1D42410F4DC96C773853419C91CDE81F1D4241F222737277385341FDF21CEA1F1D4241E9AF1F7877385341CE333AEB1F1D42419083CE7D77385341FD3D25EC1F1D4241552D7F83773853415CFFDDEC1F1D4241883C3189773853419E6964ED1F1D42415340E48E773853415D72B8ED1F1D4241D8C79794773853411813DAED1F1D424127624B9A773853413749C9ED1F1D4241539EFE9F77385341041686ED1F1D4241770BB1A577385341B37E10ED1F1D4241B33862AB773853415E8C68EC1F1D424154B511B177385341044C8EEB1F1D4241B510BFB67738534185CE81EA1F1D424164DA69BC77385341A92843E91F1D424126A211C2773853411873D2E71F1D4241EFF7B5C77738534158CA2FE61F1D4241066C56CD77385341CD4E5BE41F1D4241F38EF2D277385341B82455E21F1D424199F189D87738534130741DE01F1D42413B251CDE773853412069B4DD1F1D42417DBBA8E37738534147331ADB1F1D424175462FE97738534130064FD81F1D4241B158AFEE77385341321953D51F1D4241448528F47738534167A726D21F1D4241BD5F9AF977385341ACEFC9CE1F1D42414B7C04FF7738534196343DCB1F1D4241AA6F6604783853417BBC80C71F1D42413DCFBF097838534157D194C31F1D42411231100F78385341D7C079BF1F1D4241EA2B5714783853414FDC2FBB1F1D42413957941978385341B278B7B61F1D42413E4BC71E7838534189EE10B21F1D4241FBA0EF2378385341F1993CAD1F1D42414DF20C297838534194DA3AA81F1D4241E3D91E2E783853419D130CA31F1D424152F3243378385341B4ABB09D1F1D424115DB1E3878385341F50C29981F1D42419F2E0C3D78385341E6A475921F1D4241598CEC417838534172E4968C1F1D4241A993BF4678385341E03F8D861F1D424104E5844B78385341C52E59801F1D4241E9213C5078385341012CFB791F1D4241F3ECE45478385341B1B573731F1D4241D3E97E5978385341294DC36C1F1D424168BD095E78385341E676EA651F1D4241BA0D85627838534188BAE95E1F1D42410282F06678385341C3A2C1571F1D4241B6C24B6B7838534157BD72501F1D42418D79966F78385341079BFD481F1D42418551D0737838534188CF62411F1D4241E6F6F877783853417BF1A2391F1D42415317107C783853415F9ABE311F1D4241C8611580783853418566B6291F1D42419F8608847838534104F58A211F1D4241A137E98778385341AEE73C191F1D4241FB27B78B7838534104E3CC101F1D4241530C728F78385341228E3B081F1D4241C69A199378385341BF9289FF1E1D4241F68AAD9678385341149DB7F61E1D424101962D9A78385341D45BC6ED1E1D42419376999D783853412180B6E41E1D4241E8E8F0A07838534177BD88DB1E1D4241D1AA33A478385341A4C93DD21E1D42410CE9B4A378385341C005C9C21E1D42418AD058A378385341D07950B31E1D424171681FA378385341A258D5A31E1D424132B508A3783853413AD558941E1D42418DB814A378385341BA22DC841E1D4241987143A378385341427460751E1D4241B2DC94A378385341E3FCE6651E1D42418CF308A4783853417FEF70561E1D42412CAD9FA478385341B37EFF461E1D4241DDFD58A578385341C8DC93371E1D42414BD734A678385341893B2F281E1D42416A2833A7783853413FCCD2181E1D424189DD53A8783853418CBF7F091E1D424147E096A9783853415A4537FA1D1D4241A317FCAA78385341BE8CFAEA1D1D4241ED6783AC78385341E9C3CADB1D1D4241D7B22CAE783853410718A9CC1D1D42416BD7F7AF783853412EB596BD1D1D42411CB2E4B17838534145C694AE1D1D4241B81CF3B378385341EC74A49F1D1D42417AEE22B67838534166E9C6901D1D424101FC73B878385341824AFD811D1D42416117E6BA7838534184BD48731D1D4241121079BD783853410C66AA641D1D42410DB32CC078385341046623561D1D4241BCCA00C37838534188DDB4471D1D4241061FF5C578385341CBEA5F391D1D4241537509C97838534108AA252B1D1D424195903DCC783853416835071D1D1D42413F3191CF78385341EAA4050F1D1D42415A1504D378385341530E22011D1D424184F895D67838534116855DF31C1D4241E89346DA783853413A1AB9E51C1D4241639E15DE783853414EDC35D81C1D424166CC02E2783853414DD7D4CA1C1D424114D00DE6783853418A1497BD1C1D42413E5936EA783853419F9A7DB01C1D42416E157CEE78385341546D89A31C1D4241EAAFDEF278385341918DBB961C1D4241B9D15DF77838534140F9148A1C1D4241AB21F9FB783853414AAB967D1C1D42416D44B000793853416D9B41711C1D424173DC8205793853413EBE16651C1D42411D8A700A793853410B0517591C1D4241ACEB780F79385341C95D434D1C1D4241519D9B147938534102B39C411C1D42413439D81979385341C7EB23361C1D42417A572E1F793853419CEBD92A1C1D4241518E9D24793853415E92BF1F1C1D4241EE71252A7938534140BCD5141C1D4241A694C52F79385341B3411D0A1C1D4241E5867D357938534150F796FF1B1D424145D74C3B79385341D0AD43F51B1D42418A12334179385341F83124EB1B1D4241BBC32F47793853418D4C39E11B1D42411974424D7938534139C283D71B1D424134AB6A53793853418B5304CE1B1D4241F1EEA75979385341E0BCBBC41B1D424194C3F95F7938534151B6AABB1B1D4241C5AB5F6679385341AEF3D1B21B1D4241A628D96C79385341682432AA1B1D4241CFB96573793853418AF3CBA11B1D42415DDD047A79385341A307A0991B1D4241FF0FB68079385341C402AF911B1D4241FFCC7887793853416C82F9891B1D4241468E4C8E793853417A1F80821B1D424172CC3095793853412A6E437B1B1D4241D7FE249C7938534101FE43741B1D42418B9B28A379385341C859826D1B1D424174173BAA793853417D07FF661B1D424152E65BB1793853414888BA601B1D4241C77A8AB8793853417558B55A1B1D42416346C6BF793853416BEFEF541B1D4241B6B90EC7793853419BBF6A4F1B1D42414A4463CE793853418136264A1B1D4241C654C3D57938534194BC22451B1D4241E5582EDD7938534141B560401B1D424188BDA3E479385341E57EE03B1B1D4241C7EE22EC79385341C272A2371B1D4241F357ABF379385341FAE4A6331B1D4241A8633CFB793853418824EE2F1B1D4241D77BD5027A3853413C7B782C1B1D4241D309760A7A385341B12D46291B1D42415A761D127A3853414D7B57261B1D42419E29CB197A385341369EAC231B1D4241598B7E217A38534153CB45211B1D4241D50237297A3853414632231F1B1D4241F4F6F3307A38534166FD441D1B1D42413DCEB4387A385341BE51AB1B1B1D4241EFEE78407A3853410C4F561A1B1D424109BF3F487A385341BA0F46191B1D42414FA408507A385341E0A87A181B1D42415E04D3577A3853413E2AF4171B1D4241B7449E5F7A385341419EB2171B1D4241C8CA69677A385341FC09B6171B1D4241FAFB346F7A3853412D6DFE171B1D4241BD3DFF767A38534136C28B181B1D424193F5C77E7A38534125FE5D191B1D424121898E867A385341B210751A1B1D42412E5E528E7A3853413BE4D01B1B1D4241B6DA12967A385341D15D711D1B1D42410A65CF9D7A385341315D561F1B1D4241B56387A57A385341C7BC7F211B1D4241A53D3AAD7A385341B551ED231B1D42412A5AE7B47A385341D3EB9E261B1D42410B218EBC7A385341B75594291B1D424189FA2DC47A385341B354CD2C1B1D4241724FC6CB7A385341DEA849301B1D4241208956D37A385341180D09341B1D42419C11DEDA7A3853410D370B381B1D42418F535CE27A3853413FD74F3C1B1D42415FBAD0E97A3853410C99D6401B1D424136B23AF17A385341AB229F451B1D42410AA899F87A3853414315A94A1B1D4241B009EDFF7A385341E40CF44F1B1D4241DF4534077B38534198A07F551B1D42413ECC6E0E7B38534165624B5B1B1D4241740D9C157B3853415ADF56611B1D42412C7BBB1C7B385341979FA1671B1D42412388CC237B38534151262B6E1B1D424136A8CE2A7B385341E4F1F2741B1D42416950C1317B385341DA7BF87B1B1D4241F0F6A3387B385341F1383B831B1D42413F13763F7B3853412A99BA8A1B1D4241131E37467B385341D60776921B1D42417991E64C7B3853419DEB6C9A1B1D4241DCE883537B3853418DA69EA21B1D42410DA10E5A7B38534122960AAB1B1D42414F3886607B3853415913B0B31B1D4241652EEA667B385341BA728EBC1B1D42418F043A6D7B3853416104A5C51B1D4241A03D75737B3853411314F3CE1B1D4241065E9B797B38534148E977D81B1D4241CEEBAB7F7B3853413AC732E21B1D4241B26EA6857B385341F2EC22EC1B1D424123708A8B7B385341569547F61B1D42414A7B57917B38534143F79F001C1D4241201D0D977B3853418B452B0B1C1D42416CE4AA9C7B38534112AFE8151C1D4241C86130A27B385341DD5ED7201C1D4241B6279DA77B3853411B7CF62B1C1D4241A0CAF0AC7B3853413D2A45371C1D4241E3E02AB27B3853410489C2421C1D4241D5024BB77B38534196B46D4E1C1D4241D3CA50BC7B38534186C5455A1C1D42413CD53BC17B385341F3D049661C1D42418EC00BC67B38534192E878721C1D4241552DC0CA7B385341C01AD27E1C1D424145BE58CF7B3853419A72548B1C1D42413918D5D37B3853410CF8FE971C1D42413AE234D87B385341E6AFD0A41C1D424189C577DC7B385341EB9BC8B11C1D42411258D0AE81385341B7B7329F241D4241');


--
-- Data for Name: vias; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.vias (gid, nombre, tipo, longitud_m, fecha_actualizacion, geom) VALUES (1, 'Vía principal', 'mixta', 400.00, '2026-11-15 15:57:04.800029', '0105000020A1240000010000000102000000020000000000000028B15241000000002BC94041000000008CB15241000000002BC94041');


--
-- Data for Name: vias_real; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.vias_real (id, nombre, tipo_via, superficie, estado, long_m, geom) VALUES (1, 'Principal_a', 'Vehicular', 'Asfalto', 'Bueno', 574.80, '0102000020A124000087010000C27D2996B8385341F722CD3A0F1D4241F0727E58B838534189344A7D0F1D4241F03D681BB8385341A340DDC10F1D4241EE71EBDEB73853418B248108101D42419A960CA3B7385341EB953051101D4241C727D067B73853413923E69B101D42412E953A2DB73853411C349CE8101D4241F84150F3B6385341D8094D37111D4241868415BAB6385341C1BFF287111D42410AA68E81B6385341A34B87DA111D424145E2BF49B6385341417E042F121D42412C67AD12B6385341C0036485121D424199545BDCB538534127649FDD121D4241FCBBCDA6B5385341DC03B037131D424112A00872B538534120248F93131D424190F40F3EB53853418EE335F1131D4241DF9DE70AB5385341A63E9D50141D4241CB7093D8B43853414A10BEB1141D42413C3217A7B438534152129114151D4241F2967676B43853410DDE0E79151D42413743B546B4385341D8EC2FDF151D42419ACAD617B4385341A498EC46161D4241B3AFDEE9B3385341941C3DB0161D4241D463D0BCB33853418995191B171D4241CE46AF90B3385341BE027A87171D4241ADA67E65B3385341624656F5171D42417FBF413BB33853412D26A664181D42410FBBFB11B3385341064C61D5181D4241A5B0AFE9B23853419F467F47191D4241D8A460C2B2385341178AF7BA191D42414A89119CB23853419C70C12F1A1D4241733CC576B2385341173BD4A51A1D424166897E52B2385341C911271D1B1D42419F27402FB23853410305B1951B1D4241D1BA0C0DB2385341C30D690F1C1D4241B3D2E6EBB13853416C0E468A1C1D4241C4EAD0CBB13853416CD33E061D1D4241C407A669AB385341323E0E5E2F1D4241F2735749AB385341D03771922F1D424125B69528AB38534111D9B6C52F1D4241BB4C6307AB385341C43ADBF72F1D4241A2BEC2E5AA385341C38BDA28301D42412B9BB6C3AA3853413611B158301D4241D77941A1AA385341DE265B87301D424127FA657EAA385341583FD5B4301D424164C3265BAA38534166E41BE1301D424173848637AA38534134B72B0C311D424198F38713AA38534194700136311D424141CE2DEFA938534144E1995E311D4241E1D87ACAA938534126F2F185311D4241A2DE71A5A938534180A406AC311D424140B11580A93853413912D5D0311D4241CB28695AA93853410A6E5AF4311D424172236F34A9385341BC039416321D424146852A0EA938534156387F37321D42410C389EE7A8385341588A1957321D4241FA2ACDC0A8385341E3916075321D42418152BA99A8385341EE005292321D424117A86872A838534170A3EBAD321D4241FA29DB4AA83853418D5F2BC8321D4241F0DA1423A8385341BD350FE1321D42411BC218FBA7385341F24095F8321D4241B2EAE9D2A7385341C2B6BB0E331D4241C4638BAAA738534186E78023331D42410A400082A7385341793EE336331D42419A954B59A7385341DB41E148331D4241BA7D7030A73853410B937959331D424196147207A7385341A5EEAA68331D42410F7953DEA6385341942C7476331D42417DCC17B5A63853413140D482331D42416432C28BA63853415138CA8D331D42414AD05562A63853415A3F5597331D424170CDD538A6385341559B749F331D42419152450FA6385341F6AD27A6331D4241AA89A7E5A5385341B0F46DAB331D4241C19DFFBBA5385341B70847AF331D42419BBA5092A5385341119FB2B1331D4241880C9E68A53853419288B0B2331D42411FC0EA3EA5385341E7B140B2331D424108023A15A5385341912363B0331D4241B5FE8EEBA4385341ED0118AD331D424129E2ECC1A4385341298D5FA8331D4241BDD75698A438534143213AA2331D4241D709D06EA43853410236A89A331D4241BEA15B45A4385341E95EAA91331D42414AC7FC1BA4385341364B4187331D4241B4A0B6F2A3385341C4C56D7B331D424152528CC9A33853410FB5306E331D42415BFE80A0A3385341111B8B5F331D4241ACC49777A33853413A157E4F331D424188C2D34EA338534157DC0A3E331D42415B123826A338534174C4322B331D424183CBC7FDA2385341CF3CF716331D4241645373D4A238534127F3C412331D424154C729ABA2385341758B270D331D42416D4FEE81A23853419C731F06331D4241BF12C458A23853414035ADFD321D42410137AE2FA2385341B175D1F3321D42415CE0AF06A2385341E5F58CE8321D42413131CCDDA13853416792E0DB321D4241D34906B5A13853414543CDCD321D42415048618CA1385341FC1B54BE321D42413148E063A13853416D4B76AD321D42414162863BA1385341B41B359B321D424148AC5613A138534120F29187321D4241DB3854EBA03853410D4F8E72321D4241151782C3A0385341C9CD2B5C321D42415F52E39BA03853417B246C44321D424138F27A74A0385341F423512B321D4241F4F94B4DA03853419BB7DC10321D424184685926A03853413BE510F5311D42413538A6FF9F385341E3CCEFD7311D42418A5E35D99F385341B9A87BB9311D4241E5CB09B39F385341CECCB699311D4241626B268D9F385341F2A6A378311D424198228E679F38534187BE4456311D424160D143429F38534147B49C32311D42419C514A1D9F3853411D42AE0D311D42410277A4F89E385341E23A7CE7301D4241E00E55D49E385341318A09C0301D4241EBDF5EB09E38534127345997301D424103AAC48C9E3853412C556E6D301D4241012689699E385341B2214C42301D42418305AF469E385341FCE5F515301D4241AEF238249E385341D7056FE82F1D4241099029029E3853415DFCBAB92F1D42413B7883E09D385341AE5BDD892F1D4241E13D49BF9D385341A8CCD9582F1D4241596B7D9E9D385341A80EB4262F1D42418D82227E9D38534135F76FF32E1D4241C8FC3A5E9D385341BE7111BF2E1D4241814AC93E9D3853414A7F9C892E1D424131D3CF1F9D385341273615532E1D424115F550019D385341A0C17F1B2E1D424117054FE39C385341A661E0E22D1D42418D4ECCC59C3853417F6A3BA92D1D42411413CBA89C3853417244956E2D1D4241648A4D8C9C3853416F6BF2322D1D42411CE255709C385341B96E57F62C1D4241AD3DE6549C3853418BF0C8B82C1D424115B6003A9C385341BEA54B7A2C1D4241C659A71F9C3853416E55E43A2C1D42417E2CDC059C3853419BD897FA2B1D42411927A1EC9B385341CC196BB92B1D42416E37F8D39B385341A91463772B1D42412A40E3BB9B385341A4D584342B1D4241A71864A49B3853418B79D5F02A1D4241CC8C7C8D9B3853412E2D5AAC2A1D4241EB5C2E779B385341EE2C18672A1D4241983D7B619B38534164C414212A1D424191D7644C9B385341EE4D55DA291D424191C7EC379B3853414D32DF92291D4241409E14249B38534139E8B74A291D424106E0DD109B385341F5F3E401291D4241B7780CEA993853416ADDE6E5251D424131D794C99838534148C8C6C0221D4241AE5389AF9738534141E7B7921F1D4241D8DDFB9B963853416FFEED5B1C1D4241A7FBFD8E9538534116609D1C191D42414DC8A0889438534143E9FAD4151D42418794B269943853410482CE80151D4241E7DC804B9438534116A0952B151D4241AFEF0D2E943853416AC556D5141D42418A0C5C1194385341EF87187E141D424164646DF5933853411491E125141D4241491944DA93385341479DB8CC131D4241283EE2BF93385341727BA472131D4241BFD649A693385341720CAC17131D424165D77C8D933853419342D6BB121D4241E8247D75933853410B212A5F121D42416A944C5E933853416ABBAE01121D42413CEBEC479338534118356BA3111D4241C0DE5F3293385341C0C06644111D42413B14A71D93385341CD9FA8E4101D4241C320C40993385341D5213884101D42411489B8F6923853410FA41C23101D42417DC185E492385341BD905DC10F1D4241BD2D2DD392385341A35E025F0F1D4241EB20B0C2923853416F9012FC0E1D424159DD0FB39238534128B495980E1D42417A944DA4923853419B6293340E1D4241D6666A9692385341C43E13D00D1D4241E2636789923853413DF51C6B0D1D4241008A457D92385341A43BB8050D1D424155C605729238534108D0EC9F0C1D4241C9F4A867923853414E78C2390C1D4241F0DF2F5E92385341990141D30B1D4241F7409B5592385341B73F706C0B1D42419CBFEB4D92385341800C58050B1D42411DF22147923853414447009E0A1D4241285D3E41923853412CD470360A1D4241E673413C92385341A29BB1CE091D4241D0972B3892385341B489CA66091D4241C918FD34923853417F8DC3FE081D42410335B632923853418C98A496081D4241FE185731923853413C9E752E081D42418CDFDF309238534125933EC6071D4241C991503192385341806C075E071D42411C27A93292385341831FD8F5061D42413285E93492385341CEA0B88D061D42410D80113892385341CCE3B025061D4241F8D9203C9238534115DAC8BD051D42419843174192385341D8720856051D4241EC5BF446923853413D9A77EE041D424153B0B74D92385341C8381E87041D42419BBC605592385341C4320420041D4241970D8944923853410E570535FC1C42419AD1F04292385341FD52C049F41C4241F3209850923853413A0EA95EEC1C4241C0347E6D92385341DD6D3374E41C42417AA6AC5C923853417E0AAEA0E31C4241BDB1AC4D9238534105999ECCE21C4241B2747F4092385341DCE614F8E11C4241BBEA25359238534188CA2023E11C424160ECA02B923853417E22D24DE01C42413A2FF12392385341F0D33878DF1C4241F645171E92385341A2C964A2DE1C42412EA0131A92385341B7F265CCDD1C42417E8AE6179238534184414CF6DC1C42416B2E90179238534161AA2720DC1C424168921019923853416E22084ADB1C4241D299671C92385341759EFD73DA1C4241F604952192385341A811189ED91C424114719828923853417A6C67C8D81C42416458713192385341709BFBF2D71C424121121F3C92385341E885E41DD71C424194D2A04892385341F60C3249D61C42412FABF556923853412B0AF474D51C42418C8A1C67923853416C4E3AA1D41C4241913C147992385341C1A014CED31C42417C6ADB8C923853412EBD92FBD21C4241039B70A2923853417F53C429D21C42417032D2B9923853412106B958D11C4241BA72FED292385341F7688088D01C4241AF7BF3ED9238534132002AB9CF1C42410F4BAF0A93385341263FC5EACE1C4241B7BC2F29933853412887611DCE1C4241CE8A72499338534165260E51CD1C4241E44D756B93385341BD56DA85CC1C42412C7D358F93385341A33CD5BBCB1C4241A76EB0B493385341FCE50DF3CA1C42415957E3DB933853410149932BCA1C4241774BCB04943853411B437465C91C4241AE3E652F94385341D397BFA0C81C42414904AE5B94385341ACEF83DDC71C4241834FA2899438534113D7CF1BC71C4241B2B33EB99438534148BDB15BC61C424196A47FEA9438534149F3379DC51C42419876611D95385341C2AA70E0C41C4241105FE0519538534100F56925C41C42418D74F88795385341E0C1316CC31C424122AFA5BF95385341CBDED5B4C21C4241ABE8E3F895385341A9F563FFC11C42412FDDAE3396385341E08BE94BC11C4241F62C0DEB963853412C356196BF1C42413D3A12A697385341FBB7FDE6BD1C424103ACB064983853414FDEDD3DBC1C424187E7DA2699385341B7FF1F9BBA1C42413B1183EC9938534122FFE1FEB81C4241C70D9BB59A385341C1484169B71C4241048314829B385341E9CF5ADAB51C424103D9E0519C385341050D4B52B41C4241223BF1249D38534190FB2DD1B21C424176D38A809D385341CC65283BB21C42412711AAE79D3853415DC5F316B11C424183826F6C9E38534167514BC7AD1C42413D24FE899E385341A268BC85AC1C4241969D39EC9E3853413A4D8A3AAB1C4241A94DC5099F38534173003816AA1C42415AD022FB9E38534114C18949A91C4241752D1D009F38534183286190A81C4241D2DA2E009F385341C674F5E0A71C42413005ECF99E385341148122FCA71C4241C925D9F09E38534124354391A71C42411EB290DA9E3853418D7097ADA61C42413AFA57C29E3853418914B4CAA51C4241F7C530A89E385341F4CEA9E8A41C42412E6E31969E385341D8B053B5A31C4241D44F3E769E38534143EFE9E1A21C4241258666639E385341C8973BA0A11C424150039A419E38534114253BC2A01C42417209EA1D9E385341662666E59F1C42415FD5E4069E3853418B7E503C9F1C4241632432109E385341A397348D9E1C42410F05840E9E3853418075C34D9E1C42416C69640D9E38534107E7450E9E1C4241D767D30C9E385341E3DBC0CE9D1C4241990BD10C9E3853415144398F9D1C4241DB545D0D9E385341C310B44F9D1C4241BB38780E9E3853417A3136109D1C42413AA121109E3853412496C4D09C1C4241436D59129E3853417E2D64919C1C4241B3701F159E385341EDE419529C1C4241567473189E3853411CA8EA129C1C4241F035551C9E3853419F60DBD39B1C42413B68C4209E3853418EF5F0949B1C4241FBB2C0259E385341204B30569B1C4241EFB2492B9E3853414E429E179B1C4241F0F95E319E38534174B83FD99A1C4241EE0E00389E385341E986199B9A1C4241F56D2C3F9E385341A482305D9A1C42414088E3469E385341DE7B891F9A1C424140C4244F9E385341A83D29E2991C4241A97DEF579E385341968D14A5991C4241830543619E3853415F2B5068991C424127A21E6B9E38534174D0E02B991C4241688F81759E385341B22FCBEF981C42418BFE6A809E385341F6F413B4981C42416116DA8B9E385341C9C4BF78981C42415AF3CD979E385341023CD33D981C42418FA745A49E38534166EF5203981C4241DC3A40B19E385341526B43C9971C4241F2AABCBE9E3853415B33A98F971C424162EBB9CC9E385341FDC18856971C4241C1E536DB9E3853413788E61D971C4241B37932EA9E3853413BEDC6E5961C4241007DABF99E385341124E2EAE961C4241BBBBA0099F38534146FD2077961C42413FF8101A9F3853418F42A340961C424164EBFA2A9F385341775AB90A961C424185445D3C9F3853410C7667D5951C4241A2A9364E9F3853418CBAB1A0951C42417AB785609F38534111419C6C951C4241A50149739F3853413A162B39951C4241B3127F869F385341E6396206951C4241466C269A9F385341DC9E45D4941C424133873DAE9F3853417E2AD9A2941C4241A1D3C2C29F3853417BB42072941C42411CB9B4D79F38534186062042941C4241CE9611ED9F38534108DCDA12941C424180C3D702A0385341D5E154E4931C4241D68D0519A0385341E1B591B6931C4241613C992FA038534102E79489931C4241C70D9146A03853419BF4615D931C4241E538EB5DA03853415F4EFC31931C4241F3ECA575A03853410D546707931C4241A851BF8DA03853412A55A6DD921C4241598735A6A0385341BF90BCB4921C42412DA706BFA03853411835AD8C921C424135C330D8A03853418A5F7B65921C424194E6B1F1A03853412D1C2A3F921C4241AB15880BA1385341A665BC19921C4241424EB125A1385341E72435F5911C4241A5872B40A1385341F93097D1911C4241DBB2F45AA1385341C04EE5AE911C4241C3BA0A76A1385341C630228D911C424143846B91A13853410577506C911C424173EE14ADA1385341B4AE724C911C4241C7D204C9A13853410F528B2D911C42412F0539E5A13853412CC89C0F911C42415854AF01A2385341CA64A9F2901C4241C389651EA23853411C68B3D6901C4241FC69593BA2385341AAFEBCBB901C4241C1B48858A23853411441C8A1901C42413625F175A2385341F933D788901C42410B729093A2385341C1C7EB70901C4241AA4D64B1A238534182D8075A901C42416B666ACFA2385341D32D2D44901C42413522627AA33853413298B1BD8F1C42419C3E2B24A43853411A786C318F1C4241A107B9CCA43853412E4C689F8E1C4241DDE0FE73A53853411D01B0078E1C42417246F019A6385341D9F04E6A8D1C4241FBCD80BEA6385341B6E150C78C1C42417527A461A73853418E05C21E8C1C42413D1E4E03A8385341D1F8AE708B1C4241D89972A3A83853419AC124BD8A1C4241FE9E0542A9385341B3CE30048A1C42416B50FBDEA938534193F6E045891C4241C7EF477AAA38534154764382881C424188DEDF13AB385341A6F066B9871C4241D09EB7ABAB385341B66C5AEB861C42414AD4C341AC38534107552D18861C42410145F9D5AC3853415776EF3F851C424139DA4C68AD38534165FEB062841C424143A1B3F8AD385341C47A8280831C424150CC2287AE38534196D77499821C42413BB38F13AF385341505E99AD811C424161D4EF9DAF38534166B401BD801C424157D53826B038534104DABFC77F1C4241C58360ACB0385341A828E6CD7E1C424118D65C30B1385341D05187CF7D1C42414FEC23B2B1385341895DB6CC7C1C4241AB770FDCB1385341547576267C1C4241AB770FDCB1385341547576267C1C4241AB770FDCB1385341547576267C1C4241BB38EA05B23853413A5C87267C1C4241BB38EA05B23853413A5C87267C1C4241BB38EA05B23853413A5C87267C1C4241BB38EA05B23853413A5C87267C1C4241BB38EA05B23853413A5C87267C1C4241');
INSERT INTO cartografia.vias_real (id, nombre, tipo_via, superficie, estado, long_m, geom) VALUES (2, 'Principal_b', 'vehicular', 'asfalto', 'buena', 457.57, '0102000020A124000030010000108766BAA93853411B687B8E311D4241F5F5BB70A9385341FC7AF23B321D42415AEA9928A93853416B06F0EB321D4241190106E2A8385341B458669E331D424115B8059DA8385341E98E4753341D4241C96D9E59A8385341F195850A351D4241DC60D517A8385341A82B12C4351D4241B3AFAFD7A7385341F0DFDE7F361D42411C583299A7385341DE15DD3D371D4241DA36625CA7385341D004FEFD371D42414B074421A73853419DB932C0381D42410963DCE7A6385341BB176C84391D424192C12FB0A63853416BDA9A4A3A1D4241E477427AA6385341ED95AF123B1D42412CB81846A6385341AEB89ADC3B1D42418791B613A6385341838C4CA83C1D424188EF1FE3A5385341DE37B5753D1D424157965093A53853410A85E35B3E1D4241C56D8645A5385341E6A5C8443F1D4241D471C7F9A4385341BEAF5230401D42413D7619B0A4385341CD836F1E411D424110268268A43853419FD00C0F421D424133030723A438534179131802431D42410366ADDFA3385341CA997EF7431D4241E17C7A9EA338534196822DEF441D4241D14B735FA3385341EDBF11E9451D42411EAC9C22A3385341621818E5461D4241EA4BFBE7A238534186282DE3471D4241DAAD93AFA238534164643DE3481D42414C2D338EA2385341C0B06897501D42416B212F5CA23853417B1E304A581D4241CD150C59A23853417E8427B5581D4241753CFA54A23853410823FF1F591D42418BE5F94FA2385341BAC1AE8A591D424193730B4AA23853414A2B2EF5591D4241625B2F43A2385341202E755F5A1D42411524663BA2385341FC9C7BC95A1D42410467B032A23853419A4F39335B1D4241C2CF0E29A23853414623A69C5B1D4241FD1B821EA23853418FFBB9055C1D4241831B0B13A2385341D6C26C6E5C1D424123B0AA06A2385341F66AB6D65C1D4241A4CD61F9A1385341E0ED8E3E5D1D4241AF7931EBA1385341394EEEA55D1D4241B9CB1ADCA1385341FB97CC0C5E1D4241F5EC1ECCA13853410BE121735E1D424134183FBBA1385341D949E6D85E1D4241D3997CA9A1385341FDFD113E5F1D4241A0CFD896A1385341CC349DA25F1D4241BB285583A1385341F6318006601D42418025F36EA13853411C46B369601D42416957B459A138534166CF2ECC601D4241E4609A43A13853411C3AEB2D611D424146F5A62CA13853413C01E18E611D42419AD8DB14A13853410DAF08EF611D424182DF3AFCA0385341ADDD5A4E621D424115EFC5E2A0385341AA37D0AC621D4241BBFC7EC8A03853419178610A631D4241040E68ADA0385341786D0767631D424180DBA895A038534159A562E0631D4241F797DC7CA038534193B0E858641D4241E4270563A03853416E5C90D0641D424128842448A03853412F875047651D4241E4B93C2CA0385341C32020BD651D424146EA4F0FA0385341752BF631661D4241754A60F19F3853419BBCC9A5661D42414B2370D29F38534144FD9118671D42413ED181B29F385341E62A468A671D424128C497919F3853410C98DDFA671D4241167FB46F9F385341F8AC4F6A681D42412298DA4C9F38534150E893D8681D42412DB80C299F385341C8DFA145691D4241C09A4D049F385341BB4071B1691D4241C90DA0DE9E385341D7D0F91B6A1D424169F106B89E385341BF6E33856A1D4241BD3785909E385341A01216ED6A1D4241A0E41D689E385341D9CE99536B1D4241740DD43E9E3853418CD0B6B86B1D4241E2D8AA149E3853414060651C6C1D4241A57EA5E99D38534171E29D7E6C1D42413E47C7BD9D38534126D858DF6C1D4241C08B13919D38534188DF8E3E6D1D424186B58D639D3853416CB4389C6D1D4241FB3D39359D385341E4304FF86D1D424142AE19069D385341CA4DCB526E1D4241099F32D69C3853414E23A6AB6E1D4241A95675AE9C385341D82C3EED6E1D4241C0B02A869C38534160427E2D6F1D4241539F555D9C3853417BB1616C6F1D4241921EF9339C38534139E1E3A96F1D42418834180A9C385341815200E66F1D4241F6F0B5DF9B3853415DA0B220701D4241116DD5B49B3853415280F659701D424141CB79899B385341B0C2C791701D4241F836A65D9B385341DD5222C8701D424167E45D319B385341A23702FD701D42414B10A4049B3853417B936330711D4241A8FF7BD79A385341D7A44262711D424197FFE8A99A38534164C69B92711D42410165EE7B9A385341526F6BC1711D42415D8C8F4D9A3853419433AEEE711D42417BD9CF1E9A38534120C4601A721D42413EB7B2EF993853412DEF7F44721D424160973BC09938534173A0086D721D42412AF26D90993853415EE1F793721D42413B464D609938534149D94AB9721D42414518DD2F99385341B2CDFEDC721D4241CAF220FF983853416F2211FF721D4241D6651CCE98385341DF597F1F731D4241C506D39C983853411415473E731D4241F46F486B983853410614665B731D42418E40803998385341B535DA76731D4241361C7E07983853415C78A190731D4241D2AA45D5973853418BF9B9A8731D42413C98DAA29738534152F621BF731D424102944070973853415DCBD7D3731D424123517B3D9738534118F5D9E6731D42419677AA5395385341AA039F14751D4241D043486C9338534181FE8D51761D4241EB26738791385341C219939D771D4241356949A58F385341559899F8781D4241619434878F38534163EAFB0E791D4241E98CEF688F38534155BE5724791D4241FF967C4A8F385341C67AAB38791D42414BFADD2B8F385341189AF54B791D4241AB01160D8F3853418FAA345E791D424124FB26EE8E3853416E4E676F791D4241A83713CF8E385341123C8C7F791D4241DD0ADDAF8E385341063EA28E791D424106CB86908E3853412533A89C791D4241CAD012718E385341A10E9DA9791D42410A7783518E38534123D87FB5791D4241B11ADB318E385341D8AB4FC0791D4241911A1C128E38534185BA0BCA791D424126D748F28D3853419149B3D2791D424175B263D28D3853411BB345DA791D4241D50F6FB28D3853410066C2E0791D4241CF536D928D385341E7E528E6791D4241DCE360728D38534150CB78EA791D424148264C528D38534191C3B1ED791D4241008231328D385341E690D3EF791D42415C5E13128D385341720ADEF0791D4241FF22F4F18C385341421CD1F0791D42419937D6D18C3853414DC7ACEF791D4241C403BCB18C385341762171ED791D4241D9EEA7918C3853418B551EEA791D4241AF5F9C718C3853413EA3B4E5791D424182BC9B518C385341275F34E0791D4241BE6AA8318C385341B6F29DD9791D4241CCCEC4118C3853412EDCF1D1791D4241E64BF3F18B385341A1AE30C9791D4241EF4336D28B385341DA115BBF791D4241431790B28B3853415BC271B4791D4241832403938B385341499175A8791D42416EC891738B3853415E64679B791D4241B45D3E548B385341D635488D791D4241C63C0B358B3853416014197E791D4241AABBFA158B3853410823DB6D791D4241CE2D0FF78A3853411D998F5C791D4241DDE34AD88A38534123C2374A791D4241902BB0B98A385341B0FDD436791D4241814F419B8A38534158BF6822791D42410A97007D8A385341928EF40C791D42410546F05E8A38534193067AF6781D42417B789D3D8A385341E99B76E4781D42413DBD731C8A385341A21951D1781D4241F99375FB893853410FF10ABD781D42411879A5DA8938534143A9A5A7781D424188E505BA89385341F3DE2291781D4241914E99998938534156448479781D4241A32562798938534104A1CB60781D424128D8625989385341DAD1FA46781D424152CF9D3989385341CCC8132C781D4241F16F151A89385341C98C1810781D4241451ACCFA883853418D390BF3771D4241C729C4DB883853417CFFEDD4771D42410CF5FFBC883853417623C3B5771D424186CD819E88385341ADFE8C95771D424167FF4B808838534177FE4D74771D424168D16062883853411CA40852771D4241A484C24488385341AE84BF2E771D42416D54732788385341CB48750A771D42411E76750A8838534176AC2CE5761D4241ED18CBED87385341DA7EE8BE761D4241CE6576D18738534117A2AB97761D4241397F79B5873853410B0B796F761D42410E81D6998738534116C15346761D424160808F7E87385341E2DD3E1C761D42415D8BA66387385341298D3DF1751D424113A91D4987385341710C53C5751D42415AD9F62E87385341D7AA8298751D42419F14341587385341C6C8CF6A751D4241D34BD7FB86385341BDD73D3C751D42412768E2E286385341085AD00C751D4241044B57CA863853417EE28ADC741D4241D2CD37B2863853413E1471AB741D424129A5175886385341D56E781A731D4241ADE12A01863853419E24B886711D4241651277AD853853410C074AF06F1D42419591015D853853416F1348576E1D42416884CF0F853853414A71CCBB6C1D42419CDAE5C584385341A670F11D6B1D4241374E497F843853416388D17D691D42412F63FE3B84385341875487DB671D4241256709FC8338534189942D37661D4241C7B8E51C823853412A65EFC75B1D42418C160E288038534135BE7368511D424149878B0E803853410323E1F4501D4241D6D003F67F38534169EF7880501D424113B878DE7F3853417C88430B501D4241A3EFEBC77F385341196249954F1D4241DB175FB27F38534152FE921E4F1D424196BED39D7F385341C8EC28A74E1D42411E5F4B8A7F38534115CA132F4E1D42410E62C7777F385341283F5CB64D1D42413E1D49667F385341A5000B3D4D1D4241A1D3D1557F38534146CE28C34C1D424136B562467F3853413C72BE484C1D4241F3DEFC377F38534187C0D4CD4B1D4241A15AA12A7F385341569674524B1D4241DE1E511E7F38534165D9A6D64A1D4241020F0D137F3853415577745A4A1D424109FBD5087F3853410A65E6DD491D4241879FACFF7E385341059E0561491D4241A7A591F77E385341BD23DBE3481D424109A385F07E385341FDFC6F66481D4241C91989EA7E3853413435CDE8471D42416F789CE57E385341DADBFB6A471D4241E219C0E17E385341C10305ED461D4241DF9FF6E07E385341A69EB3D4461D4241AA5E63E07E385341D63B5CBC461D4241886106E07E38534188B800A4461D424199AFDFDF7E38534142F2A28B461D4241D04BEFDF7E385341B7C64473461D4241003535E07E385341A613E85A461D4241CD65B1E07E385341AAB68E42461D4241B5D463E17E385341228D3A2A461D42410B744CE27E3853410674ED11461D424100326BE37E385341BF47A9F9451D42419FF8BFE47E3853410FE46FE1451D4241D0AD4AE67E385341DE2343C9451D424158330BE87E38534120E124B1451D4241DB6601EA7E385341AAF41699451D4241E8212DEC7E38534112361B81451D4241ED398EEE7E3853418D7B3369451D4241458024F17E385341C0996151451D424138C2EFF37E385341AC63A739451D424101C9EFF67E3853417BAA0622451D4241CE5924FA7E385341693D810A451D4241C7358DFD7E38534195E918F3441D4241161A2A017F385341EA79CFDB441D4241E2BFFA047F385341F0B6A6C4441D424165DCFE087F385341B266A0AD441D4241DF20360D7F385341954CBE96441D4241AA3AA0117F38534139290280441D42413CD33C167F38534157BA6D69441D42412C900B1B7F3853419DBA0253441D424135130C207F38534189E1C23C441D42414AFA3D257F38534153E3AF26441D424192DFA02A7F385341BB70CB10441D4241735934307F385341F63617FB431D42419DFAF7357F38534187DF94E5431D42410C52EB3B7F3853411B1046D0431D424116EB0D427F385341736A2CBB431D4241794D5F487F385341388C49A6431D424151FDDE4E7F385341E40E9F91431D42413B7B8C557F385341A0872E7D431D42414844675C7F3853412487F968431D424118D26E637F38534198990155431D4241DC9AA26A7F38534178464841431D42415F1102727F3853417410CF2D431D424113A58C797F3853415475971A431D424124C241817F385341D7EDA207431D424174D120897F3853419DEDF2F4421D4241AF3829917F38534104E388E2421D42415F5A5A997F3853410E3766D0421D4241E695B3A17F385341474D8CBE421D4241984734AA7F385341AA83FCAC421D4241C6C8DBB27F3853418132B89B421D4241C06FA9BB7F38534153ACC08A421D4241F28F9CC47F385341BF3D177A421D4241E779B4CD7F385341712DBD69421D4241557BF0D67F385341FABBB359421D424136DF4FE07F385341C323FC49421D4241C6EDD1E97F385341EE98973A421D4241A0EC75F37F3853414249872B421D4241C11E3BFD7F385341125CCC1C421D42419EC420078038534126F2670E421D42412F1C261180385341AA255B00421D4241FD604A1B803853410D0AA7F2411D424136CC8C2580385341FBAB4CE5411D4241B694EC2F803853413D114DD8411D42411CEF683A80385341A838A9CB411D4241D20D0145803853410B1A62BF411D42412521B44F8038534119A678B3411D42415657815A803853415FC6EDA7411D42419BDC676580385341255DC29C411D424145DB6670803853416445F791411D4241BB7B7D7B80385341BA528D87411D4241886297528438534175F0DCF73C1D4241B9D0BA3388385341BA7E328A381D4241F26B9B1E8C3853416E27E53E341D42411F1AEC129038534116704916301D4241094354CA9838534195B0C465231D4241');
INSERT INTO cartografia.vias_real (id, nombre, tipo_via, superficie, estado, long_m, geom) VALUES (4, 'Secundaria_b', 'Vehicular', 'asfalto', 'buena', 176.51, '0102000020A1240000170100008E51AE3FB3385341FF18C148181D42410264D53EB33853410B02DE4E181D424197C3EE3DB33853418E2AF354181D42414082FA3CB33853415B19005B181D4241FFB2F83BB3385341EC550461181D4241E269E93AB33853416568FF66181D424109BCCC39B3385341A5D9F06C181D424198BFA238B33853414533D872181D4241BF8B6B37B3385341ABFFB478181D4241B6382736B338534110CA867E181D4241B9DFD534B3385341861E4D84181D42410B9B7733B3385341038A078A181D4241E9850C32B33853416D9AB58F181D424197BC9430B33853419BDE5695181D4241535C102FB33853416AE6EA9A181D424152837F2DB3385341B74271A0181D4241CA50E22BB33853417785E9A5181D4241DEE4382AB3385341B34153AB181D4241AC608328B3385341960BAEB0181D42413EE6C126B33853417478F9B5181D42418D98F424B3385341D71E35BB181D42417F9B1B23B33853417E9660C0181D4241E2133721B33853416E787BC5181D42416B27471FB3385341F65E85CA181D4241AFFC4B1DB3385341B4E57DCF181D42412ABB451BB3385341A6A964D4181D4241298B3419B3385341264939D9181D4241DF951817B3385341FB63FBDD181D42414D05F214B33853415C9BAAE2181D42414D04C112B3385341F69146E7181D424184BE8510B3385341FAEBCEEB181D42416960400EB33853411C4F43F0181D42413617F10BB3385341A062A3F4181D4241EF109809B33853415CCFEEF8181D42415A7C3507B3385341C43F25FD181D4241F788C904B3385341EB5F4601191D424108675402B338534192DD5105191D42417E47D6FFB238534122684709191D4241025C4FFDB2385341C0B0260D191D4241EBD6BFFAB2385341476AEF10191D42413DEB27F8B23853415549A114191D42419ECC87F5B238534152043C18191D42415EAFDFF2B23853416F53BF1B191D424167C82FF0B2385341B2F02A1F191D4241424D78EDB2385341F9977E22191D42410C74B9EAB2385341FD06BA25191D42417873F3E7B23853415CFDDC28191D4241C38226E5B23853419B3CE72B191D4241B9D952E2B23853412A88D82E191D4241A9B078DFB23853416DA5B031191D4241644098DCB2385341B95B6F34191D424139C2B1D9B238534160741437191D4241EC6FC5D6B2385341B4BA9F39191D4241BB83D3D3B238534106FC103C191D42415338DCD0B2385341AE07683E191D4241C3C8DFCDB23853410FAFA440191D42418A70DECAB23853419AC5C642191D4241866BD8C7B2385341D120CE44191D4241F0F5CDC4B23853414998BA46191D42415E4CBFC1B2385341B0058C48191D4241B8ABACBEB2385341D044424A191D42412F5196BBB23853418C33DD4B191D4241477A7CB8B2385341EEB15C4D191D4241C6645FB5B23853411CA2C04E191D4241B14E3FB2B238534163E80850191D424149761CAFB2385341396B3551191D4241091AF7ABB23853413A134652191D42419A78CFA8B238534132CB3A53191D4241D8D0A5A5B238534112801354191D4241C1617AA2B23853410021D054191D4241796A4D9FB23853414D9F7055191D4241442A1F9CB23853417CEEF455191D42417EE0EF98B238534142045D56191D424198CCBF95B238534185D8A856191D4241132E8F92B23853416065D856191D424178445E8FB23853411DA7EB56191D42415B4F2D8CB23853413F9CE256191D42414C8EFC88B23853417745BD56191D4241DC40CC85B2385341B1A57B56191D424190A69C82B238534104C21D56191D4241DBFE6D7FB2385341C1A1A355191D42412689407CB23853416A4E0D55191D4241B8841479B2385341AED35A54191D4241C930EA75B2385341713F8C53191D424162CCC172B2385341C8A1A152191D424169969B6FB2385341F50C9B51191D4241A0CD776CB238534166957850191D42418DB05669B2385341B4513A4F191D4241877D3866B2385341A35AE04D191D4241AC721D63B238534121CB6A4C191D4241DCCD0560B23853413FC0D94A191D4241AECCF15CB23853412F592D49191D424173ACE159B23853414AB76547191D424133AAD556B238534104FE8245191D42419B02CE53B2385341ED528543191D424109F2CA50B2385341AEDD6C41191D42417EB4CC4DB238534103C8393F191D42419985D34AB2385341C03DEC3C191D424194A0DF47B2385341C46C843A191D42414340F144B2385341FB840238191D4241079F0842B238534156B86635191D4241D4F6253FB2385341CE3AB132191D42412481493CB23853415842E22F191D4241F4767339B2385341E906FA2C191D4241C510A436B238534166C2F829191D42419186DB33B2385341AFB0DE26191D4241CA0F1A31B23853418E0FAC23191D424158E35F2EB2385341B41E6120191D42418A37AD2BB2385341BB1FFE1C191D424123420229B23853411A568319191D424144385F26B23853412007F115191D4241774EC423B2385341F4794712191D4241A1B83121B23853418BF7860E191D4241FEA9A71EB2385341A1CAAF0A191D42412955261CB2385341B93FC206191D424104ECAD19B238534111A5BE02191D4241CA9F3E17B2385341A14AA5FE181D4241F8A0D814B23853410D8276FA181D4241561F7C12B2385341AB9E32F6181D4241EF492910B238534171F5D9F1181D42410B4FE00DB2385341F2DC6CED181D4241315CA10BB23853415EADEBE8181D42411B9E6C09B23853416CC056E4181D4241BD404207B23853416571AEDF181D42413B6F2205B23853410E1DF3DA181D4241E6530D03B2385341AB2125D6181D424136180301B2385341F1DE44D1181D4241D4E403FFB138534101B652CC181D424184E10FFDB138534164094FC7181D42412F3527FBB1385341FB3C3AC2181D4241DB054AF9B138534100B614BD181D4241AA7878F7B1385341F9DADEB7181D4241D7B1B2F5B1385341AF1399B2181D4241B1D4F8F3B13853412EC943AD181D42419A034BF2B1385341AF65DFA7181D42410360A9F0B13853419F546CA2181D42416F0A14EFB13853418B02EB9C181D424166228BEDB13853411EDD5B97181D424179C60EECB13853411453BF91181D424146149FEAB138534139D4158C181D424165283CE9B138534154D15F86181D4241751EE6E7B13853412DBC9D80181D424115119DE6B13853417507D07A181D4241E11961E5B1385341C926F774181D42416D5132E4B1385341A48E136F181D424148CF10E3B138534156B42569181D4241FDA9FCE1B1385341FB0D2E63181D424103F7F5E0B138534172122D5D181D4241D3CAFCDFB138534156392357181D4241C63811DFB1385341F0FA1051181D42413A5333DEB138534131D0F64A181D4241702B63DDB1385341AA32D544181D42419AD1A0DCB13853417B9CAC3E181D4241D954ECDBB138534157887D38181D424137C345DBB138534169714832181D4241AC29ADDAB13853415CD30D2C181D4241169422DAB1385341442ACE25181D42413F0DA6D9B13853419BF2891F181D424100E188D2B1385341D7061C13181D4241F4E487CBB1385341D2866F06181D42418AA4A3C4B1385341DC6E85F9171D4241FAA8DCBDB138534112C05EEC171D42412A7933B7B13853414480FCDE171D4241B999A8B0B1385341E4B95FD1171D4241E88C3CAAB1385341F67B89C3171D424191D2EFA3B1385341F0D97AB5171D42411DE8C29DB1385341AEEB34A7171D42418148B697B138534159CDB898171D4241276CCA91B13853414F9F078A171D4241F6C8FF8BB13853410E86227B171D42413BD25686B138534122AA0A6C171D4241A1F8CF80B13853410538C15C171D424132AA6B7BB13853410C60474D171D424146522A76B138534154569E3D171D42417B590C71B1385341A252C72D171D4241B325126CB13853414E90C31D171D4241021A3C67B13853412C4E940D171D4241B3968A62B138534173CE3AFD161D424135F9FD5DB1385341A156B8EC161D42411A9C9659B1385341652F0EDC161D42410DD75455B138534183A43DCB161D4241CFFE3851B1385341BD0448BA161D42412D65434DB1385341B5A12EA9161D4241F9587449B1385341D6CFF297161D42410826CC45B138534139E69586161D424126154B42B13853418B3E1975161D4241186CF13EB1385341EB347E63161D4241906DBF3BB1385341DD27C651161D42412B59B538B13853412278F23F161D42416E6BD335B1385341A288042E161D4241B8DD1933B13853414FBEFD1B161D42414AE68830B13853410A80DF09161D42413DB8202EB13853418936ABF7151D42417983E12BB1385341354C62E5151D4241BC74CB29B1385341172D06D3151D42418EB5DE27B1385341B04698C0151D4241406C1B26B1385341E7071AAE151D4241EABB8124B1385341E9E08C9B151D424168C41123B13853410943F288151D42415AA2CB21B1385341A7A04B76151D42411C6FAF20B1385341156D9A63151D4241C640BD1FB1385341721CE050151D4241312AF51EB138534199231E3E151D4241E93A571EB1385341F7F7552B151D4241387FE31DB1385341780F8918151D42411E009A1DB138534166E0B805151D42414FC37A1DB13853414CE1E6F2141D424141CB851DB1385341D98814E0141D42411117BB1DB1385341C44D43CD141D42419DA21A1EB1385341AAA674BA141D42417566A41EB1385341F809AAA7141D4241E557581FB1385341CBEDE494141D4241ED683620B1385341D3C72682141D424149883E21B1385341300D716F141D42416BA17022B13853416232C55C141D42418C9CCC23B13853411DAB244A141D4241945E5225B13853413BEA9037141D42413CC90127B138534191610B25141D4241F0BADA28B1385341DC819512141D4241ED0EDD2AB1385341A2BA3000141D4241319D082DB1385341137ADEED131D42418A3A5D2FB1385341EF2CA0DB131D424190B8DA31B1385341683E77C9131D4241B1E58034B1385341081865B7131D42412E8D4F37B138534193216BA5131D42412677463AB1385341E9C08A93131D42419268653DB1385341F159C581131D42415323AC40B1385341754E1C70131D424198DAF859B1385341F23807C2121D42416C14C574B13853415B41D514121D4241D1CC0E91B1385341976E9368111D42411BE3D3AEB138534181B54EBD101D4241121A12CEB1385341E6F71313101D42412218C7EEB13853419303F0690F1D42418367F010B23853415E91EFC10E1D424172768B34B23853412E441F1B0E1D424156979559B23853410BA88B750D1D4241FF000C80B23853412C3141D10C1D4241D4CEEBA7B2385341063B4C2E0C1D42410E0132D1B23853415B07B98C0B1D4241EF7CDBFBB238534159BD93EC0A1D4241050DE527B3385341A068E84D0A1D42415D614B55B338534169F8C2B0091D4241CD0F0B84B3385341953E2F15091D42412C9420B4B3385341CFEE387B081D4241A5D9D188B438534152EA09A0041D4241ABFB0E66B5385341E93C4CCC001D4241AA18C74BB6385341D2A94A00FD1C424166A9E839B7385341325D4F3CF91C42414A826130B838534174E6A380F51C42414A826130B838534174E6A380F51C4241F29A9611B93853419F3F6CE6EE1C4241280B8C4BB938534158371A1CEE1C42418D3AC783B938534118D5DD4FED1C4241930E44BAB93853419700C681EC1C4241328DFEEEB938534143C4E1B1EB1C42414BDDF221BA385341244C40E0EA1C4241E0461D53BA385341C0E4F00CEA1C42415B337A82BA385341FDF90238E91C4241D92D06B0BA38534102168661E81C424161E3BDDBBA38534114E08989E71C42412A239E05BB385341751B1EB0E61C4241D3DEA32DBB38534133A652D5E51C4241992ACC53BB3853410E7837F9E41C4241963D1478BB38534143A1DC1BE41C4241EC71799ABB3853416449523DE31C4241FC44F9BABB3853412AAEA85DE21C4241915791D9BB3853414522F07CE11C4241156E3FF6BB3853412B0C399BE01C4241AB700111BC385341E5E493B8DF1C4241686BD529BC385341DE3611D5DE1C4241698EB940BC385341AC9CC1F0DD1C4241FE2DAC55BC385341D7BFB50BDD1C4241C6C2AB68BC385341A757FE25DC1C4241CBE9B679BC385341E827AC3FDB1C42419B64CC88BC385341B3FFCF58DA1C42416319EB95BC38534133B87A71D91C42411CA8D5CABD38534122587D1EC91C42411CA8D5CABD38534122587D1EC91C4241');
INSERT INTO cartografia.vias_real (id, nombre, tipo_via, superficie, estado, long_m, geom) VALUES (3, 'Secundaria_a', 'vehicular', 'asfalto', 'buena', 97.37, '0102000020A12400009500000025A3E67BA338534187BCED6D451D4241E3B70D78A3385341F3B9907D451D4241FBF81174A33853417224118D451D42411BB5F36FA3385341DBC96D9C451D4241983DB36BA3385341C57AA5AB451D42416DE65067A3385341A30AB7BA451D42412E06CD62A3385341D64FA1C9451D424110F6275EA3385341CB2363D8451D4241C7116259A33853410A63FBE6451D42419DB77B54A338534153ED68F5451D42415848754FA3385341AFA5AA03461D424135274F4AA33853418B72BF11461D4241E8B90945A3385341CA3DA61F461D42418E68A53FA3385341DBF45D2D461D4241A29D223AA3385341D088E53A461D4241FEC58134A338534172EE3B48461D4241CC50C32EA3385341531E6055461D42417EAFE728A3385341E7145162461D4241C655EF22A338534195D20D6F461D42418EB9DA1CA3385341CB5B957B461D4241EF52AA16A338534114B9E687461D4241249C5E10A338534126F70094461D42418711F809A3385341F826E39F461D424182317703A3385341D65D8CAB461D4241877CDCFCA238534171B5FBB6461D4241067528F6A2385341ED4B30C2461D4241649F5BEFA2385341FD4329CD461D4241F08176E8A2385341EAC4E5D7461D4241D8A479E1A2385341A6FA64E2461D42411F9265DAA2385341DE15A6EC461D424192D53AD3A23853410F4CA8F6461D4241BEFCF9CBA238534187D76A00471D4241E596A3C4A238534186F7EC09471D4241F43438BDA23853413CF02D13471D42417569B8B5A2385341E90A2D1C471D424184C824AEA2385341DC95E924471D4241C2E77DA6A238534186E4622D471D4241575EC49EA23853418D4F9835471D4241D2C4F896A2385341CE34893D471D424127B51B8FA238534174F73445471D4241A7CA2D87A2385341FCFF9A4C471D4241EFA12F7FA238534146BCBA53471D4241DAD82177A2385341A09F935A471D42417A0E056FA2385341CC222561471D424109E3D966A23853410FC46E67471D4241DEF7A05EA23853413907706D471D42415DEF5A56A2385341B3752873471D4241EF6C084EA23853417F9E9778471D4241F314AA45A23853414A16BD7D471D4241B18C403DA23853416E779882471D4241507ACC34A2385341FF612987471D4241C2844E2CA2385341CD7B6F8B471D4241C653C723A238534171706A8F471D4241C58F371BA23853414BF11993471D4241DBE19F12A238534192B57D96471D4241BEF3000AA2385341537A9599471D4241AD6F5B01A23853417702619C471D42417900B0F8A1385341CD16E09E471D42415151FFEFA1385341048612A1471D4241DF0D4AE7A1385341B624F8A2471D42411DE290DEA138534170CD90A4471D4241597AD4D5A1385341A860DCA5471D4241188315CDA1385341CAC4DAA6471D42411CA954C4A138534135E68BA7471D4241469992BBA13853413FB7EFA7471D42419000D0B2A1385341353006A8471D4241FE8B0DAAA13853415B4FCFA7471D42418FE84BA1A1385341EC184BA7471D424139C38B98A13853411C9779A6471D4241CDC8CD8FA138534115DA5AA5471D4241FAA51287A1385341F6F7EEA3471D42412B075B7EA1385341D20C36A2471D42418D98A775A1385341AE3A30A0471D4241FE05F96CA13853417BA9DD9D471D4241F2FA4F64A13853411B873E9B471D42417622AD5BA138534154075398471D42411B271153A1385341D0631B95471D4241EDB27C4AA13853411DDC9791471D4241616FF041A1385341A1B5C88D471D424149056D39A1385341973BAE89471D424163B47F17A1385341AD611B97471D4241A4E375F5A03853413AEA5EA3471D4241622852D3A0385341F8E677AE471D4241E21917B1A03853414C8065B8471D42412E51C78EA038534153F526C1471D4241EA68656CA0385341EF9BBBC8471D424115FDF349A0385341DAE022CF471D4241D9AA7527A0385341AB475CD4471D42416210ED04A0385341E46A67D8471D42419ECC5CE29F385341F2FB43DB471D4241137FC7BF9F3853413FC3F1DC471D4241A6C72F9D9F3853412CA070DD471D42416B46987A9F3853411989C0DC471D4241789B03589F385341668BE1DA471D4241A16674359F38534167CBD3D7471D42415B47ED129F385341758497D3471D424178DC70F09E385341D8082DCE471D4241F7C301CE9E385341CAC194C7471D4241DE9AA2AB9E3853416B2FCFBF471D4241F2FC55899E385341BAE8DCB6471D42419B841E679E385341879BBEAC471D42419ACAFE449E385341680C75A1471D4241F065F9229E385341A9160195471D424193EB10019E3853413BAC6387471D42414AEE47DF9D385341A2D59D78471D424180FEA0BD9D385341E1B1B068471D424100AA1E9C9D38534166769D57471D4241D37BC37A9D385341EE6E6545471D424109FC91599D38534170FD0932471D424189AF8C389D385341029A8C1D471D4241DB17B6179D385341B9D2EE07471D424100B310F79C3853418F4B32F1461D42413EFB9ED69C3853413EBE58D9461D4241E86663B69C38534125FA63C0461D42413D6860969C38534120E455A6461D42412E6D98769C3853416476308B461D424133DF0D579C3853415BC0F56E461D42411123C3379C38534177E6A751461D4241C198BA189C3853410E224933461D4241359BF6F99B38534130C1DB13461D4241FF8F18A89B3853419C1AECBE451D424144B1FB569B38534119BD2C67451D4241B941A6069B3853416E6EA40C451D4241A4741EB79A3853416A2B5AAF441D42417C6D6A689A3853415727554F441D42414C3F901A9A38534170CB9CEC431D424162EC95CD9938534148B63887431D4241B9658181993853413BBB301F431D4241908A583699385341CFE18CB4421D4241FC2721EC9838534118655547421D424168F8E0A29838534110B392D7411D42412EA39D5A98385341F66B4D65411D424126BC5C1398385341A1618EF0401D42412FC323CD97385341D5965E79401D4241D323F887973853418C3EC7FF3F1D4241C634DF439738534142BBD1833F1D42419537DE00973853413E9E87053F1D42412958FABE96385341D2A6F2843E1D42416BAC387E963853419CC11C023E1D4241E4339E3E96385341C207107D3D1D424147D72F009638534127BED6F53C1D424150B5D256953853412EF6913E3B1D4241D5FEDFB0943853417F5D2F82391D42419CB9610E94385341B8CAC9C0371D424103B6616F93385341F2617CFA351D42416A8EE9D3923853411F93622F341D424196A6023C923853416118985F321D4241242BB6A79138534160F4388B301D424104110D1791385341997061B22E1D4241');


--
-- Data for Name: zonasverdes_real; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.zonasverdes_real (id, nombre, tipo, estado, observacio, area, geom) VALUES (1, 'Bosque up', 'bosque con rio', 'bueno', 'ninguna', 5595.12, '0106000020A1240000020000000103000000010000000C0000005FE619AC89385341A36DF31FF51C4241825F926383385341C05BD0C3F11C4241415DAEEE80385341B30D9F1DFC1C4241EA61AA2F7A3853414B0F6A5E001D4241517B070A76385341B36243AE151D4241306E0EF872385341E8E8AD3F211D4241DAC1AC407938534137E4EAB1231D4241AD80F53A81385341F7712F0B121D42417C1E77448C385341155DD63B101D42410C770CF18F385341448792AD0F1D424147CEC6CC8F3853414F535193FE1C42415FE619AC89385341A36DF31FF51C424101030000000100000004000000E234C84090385341F13683A10F1D42410C770CF18F385341448792AD0F1D424146543DF28F3853410B69513D101D4241E234C84090385341F13683A10F1D4241');


--
-- Data for Name: zonasverdes_real_backup; Type: TABLE DATA; Schema: cartografia; Owner: postgres
--

INSERT INTO cartografia.zonasverdes_real_backup (id, nombre, tipo, estado, observacio, area, geom) VALUES (1, 'Bosque up', 'bosque con rio', 'bueno', 'ninguna', 5595.12, '0103000020A1240000010000000D00000046543DF28F3853410B69513D101D424147CEC6CC8F3853414F535193FE1C42415FE619AC89385341A36DF31FF51C4241825F926383385341C05BD0C3F11C4241415DAEEE80385341B30D9F1DFC1C4241EA61AA2F7A3853414B0F6A5E001D4241517B070A76385341B36243AE151D4241306E0EF872385341E8E8AD3F211D4241DAC1AC407938534137E4EAB1231D4241AD80F53A81385341F7712F0B121D42417C1E77448C385341155DD63B101D4241E234C84090385341F13683A10F1D424146543DF28F3853410B69513D101D4241');


--
-- Data for Name: spatial_ref_sys; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.spatial_ref_sys (srid, auth_name, auth_srid, srtext, proj4text) VALUES (9377, 'EPSG', 9377, 'PROJCS["MAGNA-SIRGAS_Origen-Nacional",GEOGCS["GCS_MAGNA",DATUM["D_MAGNA",SPHEROID["GRS_1980",6378137.0,298.257222101]],PRIMEM["Greenwich",0.0],UNIT["Degree",0.0174532925199433]],PROJECTION["Transverse_Mercator"],PARAMETER["False_Easting",5000000.0],PARAMETER["False_Northing",2000000.0],PARAMETER["Central_Meridian",-73.0],PARAMETER["Scale_Factor",0.9992],PARAMETER["Latitude_Of_Origin",4.0],UNIT["Meter",1.0],AUTHORITY["EPSG",9377]]', '+proj=tmerc +lat_0=4 +lon_0=-73 +k=0.9992 +x_0=5000000 +y_0=2000000 +ellps=GRS80 +units=m +no_defs +type=crs');


--
-- Name: asignaturas_id_seq; Type: SEQUENCE SET; Schema: academico; Owner: postgres
--

SELECT pg_catalog.setval('academico.asignaturas_id_seq', 32, true);


--
-- Name: docentes_id_seq; Type: SEQUENCE SET; Schema: academico; Owner: postgres
--

SELECT pg_catalog.setval('academico.docentes_id_seq', 31, true);


--
-- Name: espacios_catalogo_id_seq; Type: SEQUENCE SET; Schema: academico; Owner: postgres
--

SELECT pg_catalog.setval('academico.espacios_catalogo_id_seq', 8, true);


--
-- Name: horarios_id_seq; Type: SEQUENCE SET; Schema: academico; Owner: postgres
--

SELECT pg_catalog.setval('academico.horarios_id_seq', 218, true);


--
-- Name: bloques_gid_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.bloques_gid_seq', 2, true);


--
-- Name: campus_real_id_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.campus_real_id_seq', 1, true);


--
-- Name: deportes_real_id_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.deportes_real_id_seq', 7, true);


--
-- Name: edificios_gid_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.edificios_gid_seq', 1, false);


--
-- Name: edificios_real_id_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.edificios_real_id_seq', 25, true);


--
-- Name: espacios_gid_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.espacios_gid_seq', 3, true);


--
-- Name: limite_campus_gid_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.limite_campus_gid_seq', 1, true);


--
-- Name: puntos_interes_gid_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.puntos_interes_gid_seq', 3, true);


--
-- Name: puntosint_real_id_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.puntosint_real_id_seq', 17, true);


--
-- Name: salones_real_id_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.salones_real_id_seq', 7, true);


--
-- Name: senderos_real_id_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.senderos_real_id_seq', 13, true);


--
-- Name: vias_gid_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.vias_gid_seq', 1, true);


--
-- Name: vias_real_id_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.vias_real_id_seq', 4, true);


--
-- Name: zonasverdes_real_id_seq; Type: SEQUENCE SET; Schema: cartografia; Owner: postgres
--

SELECT pg_catalog.setval('cartografia.zonasverdes_real_id_seq', 1, true);


--
-- Name: asignaturas asignaturas_codigo_key; Type: CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.asignaturas
    ADD CONSTRAINT asignaturas_codigo_key UNIQUE (codigo);


--
-- Name: asignaturas asignaturas_nombre_key; Type: CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.asignaturas
    ADD CONSTRAINT asignaturas_nombre_key UNIQUE (nombre);


--
-- Name: asignaturas asignaturas_pkey; Type: CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.asignaturas
    ADD CONSTRAINT asignaturas_pkey PRIMARY KEY (id);


--
-- Name: docentes docentes_nombre_key; Type: CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.docentes
    ADD CONSTRAINT docentes_nombre_key UNIQUE (nombre);


--
-- Name: docentes docentes_pkey; Type: CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.docentes
    ADD CONSTRAINT docentes_pkey PRIMARY KEY (id);


--
-- Name: espacios_catalogo espacios_catalogo_nomenclatura_key; Type: CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.espacios_catalogo
    ADD CONSTRAINT espacios_catalogo_nomenclatura_key UNIQUE (nomenclatura);


--
-- Name: espacios_catalogo espacios_catalogo_pkey; Type: CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.espacios_catalogo
    ADD CONSTRAINT espacios_catalogo_pkey PRIMARY KEY (id);


--
-- Name: horarios horarios_pkey; Type: CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.horarios
    ADD CONSTRAINT horarios_pkey PRIMARY KEY (id);


--
-- Name: bloques bloques_codigo_key; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.bloques
    ADD CONSTRAINT bloques_codigo_key UNIQUE (codigo);


--
-- Name: bloques bloques_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.bloques
    ADD CONSTRAINT bloques_pkey PRIMARY KEY (gid);


--
-- Name: campus_real campus_real_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.campus_real
    ADD CONSTRAINT campus_real_pkey PRIMARY KEY (id);


--
-- Name: deportes_real deportes_real_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.deportes_real
    ADD CONSTRAINT deportes_real_pkey PRIMARY KEY (id);


--
-- Name: edificios edificios_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.edificios
    ADD CONSTRAINT edificios_pkey PRIMARY KEY (gid);


--
-- Name: edificios_real edificios_real_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.edificios_real
    ADD CONSTRAINT edificios_real_pkey PRIMARY KEY (id);


--
-- Name: espacios espacios_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.espacios
    ADD CONSTRAINT espacios_pkey PRIMARY KEY (gid);


--
-- Name: limite_campus limite_campus_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.limite_campus
    ADD CONSTRAINT limite_campus_pkey PRIMARY KEY (gid);


--
-- Name: puntos_interes puntos_interes_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.puntos_interes
    ADD CONSTRAINT puntos_interes_pkey PRIMARY KEY (gid);


--
-- Name: puntosint_real puntosint_real_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.puntosint_real
    ADD CONSTRAINT puntosint_real_pkey PRIMARY KEY (id);


--
-- Name: salones_real salones_real_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.salones_real
    ADD CONSTRAINT salones_real_pkey PRIMARY KEY (id);


--
-- Name: senderos_real senderos_real_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.senderos_real
    ADD CONSTRAINT senderos_real_pkey PRIMARY KEY (id);


--
-- Name: vias vias_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.vias
    ADD CONSTRAINT vias_pkey PRIMARY KEY (gid);


--
-- Name: vias_real vias_real_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.vias_real
    ADD CONSTRAINT vias_real_pkey PRIMARY KEY (id);


--
-- Name: zonasverdes_real zonasverdes_real_pkey; Type: CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.zonasverdes_real
    ADD CONSTRAINT zonasverdes_real_pkey PRIMARY KEY (id);


--
-- Name: idx_catalogo_cartografia; Type: INDEX; Schema: academico; Owner: postgres
--

CREATE INDEX idx_catalogo_cartografia ON academico.espacios_catalogo USING btree (cartografia_espacio_id);


--
-- Name: idx_horarios_asignatura; Type: INDEX; Schema: academico; Owner: postgres
--

CREATE INDEX idx_horarios_asignatura ON academico.horarios USING btree (asignatura_id);


--
-- Name: idx_horarios_docente; Type: INDEX; Schema: academico; Owner: postgres
--

CREATE INDEX idx_horarios_docente ON academico.horarios USING btree (docente_id);


--
-- Name: idx_horarios_espacio_dia; Type: INDEX; Schema: academico; Owner: postgres
--

CREATE INDEX idx_horarios_espacio_dia ON academico.horarios USING btree (espacio_id, dia, hora_inicio);


--
-- Name: campus_real_geom_geom_idx; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX campus_real_geom_geom_idx ON cartografia.campus_real USING gist (geom);


--
-- Name: deportes_real_geom_geom_idx; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX deportes_real_geom_geom_idx ON cartografia.deportes_real USING gist (geom);


--
-- Name: edificios_real_geom_geom_idx; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX edificios_real_geom_geom_idx ON cartografia.edificios_real USING gist (geom);


--
-- Name: idx_bloques_geom; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX idx_bloques_geom ON cartografia.bloques USING gist (geom);


--
-- Name: idx_edificios_bloque; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX idx_edificios_bloque ON cartografia.edificios USING btree (bloque_id);


--
-- Name: idx_edificios_geom; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX idx_edificios_geom ON cartografia.edificios USING gist (geom);


--
-- Name: idx_espacios_bloque; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX idx_espacios_bloque ON cartografia.espacios USING btree (bloque_id);


--
-- Name: idx_espacios_geom; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX idx_espacios_geom ON cartografia.espacios USING gist (geom);


--
-- Name: idx_espacios_tipo; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX idx_espacios_tipo ON cartografia.espacios USING btree (tipo);


--
-- Name: idx_limite_geom; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX idx_limite_geom ON cartografia.limite_campus USING gist (geom);


--
-- Name: idx_puntos_categoria; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX idx_puntos_categoria ON cartografia.puntos_interes USING btree (categoria);


--
-- Name: idx_puntos_geom; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX idx_puntos_geom ON cartografia.puntos_interes USING gist (geom);


--
-- Name: idx_vias_geom; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX idx_vias_geom ON cartografia.vias USING gist (geom);


--
-- Name: puntosint_real_geom_geom_idx; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX puntosint_real_geom_geom_idx ON cartografia.puntosint_real USING gist (geom);


--
-- Name: salones_real_geom_geom_idx; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX salones_real_geom_geom_idx ON cartografia.salones_real USING gist (geom);


--
-- Name: senderos_real_geom_geom_idx; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX senderos_real_geom_geom_idx ON cartografia.senderos_real USING gist (geom);


--
-- Name: vias_real_geom_geom_idx; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX vias_real_geom_geom_idx ON cartografia.vias_real USING gist (geom);


--
-- Name: zonasverdes_real_geom_geom_idx; Type: INDEX; Schema: cartografia; Owner: postgres
--

CREATE INDEX zonasverdes_real_geom_geom_idx ON cartografia.zonasverdes_real USING gist (geom);


--
-- Name: v_resumen_bloques _RETURN; Type: RULE; Schema: cartografia; Owner: postgres
--

CREATE OR REPLACE VIEW cartografia.v_resumen_bloques AS
 SELECT b.gid,
    b.codigo,
    b.nombre,
    b.num_pisos,
    b.area_m2 AS area_bloque_m2,
    count(e.gid) AS total_espacios,
    COALESCE(sum(e.area_m2), (0)::numeric) AS area_espacios_m2,
    COALESCE(sum(e.capacidad), (0)::bigint) AS capacidad_total,
    b.geom
   FROM (cartografia.bloques b
     LEFT JOIN cartografia.espacios e ON ((e.bloque_id = b.gid)))
  GROUP BY b.gid;


--
-- Name: bloques trg_bloques_poligono; Type: TRIGGER; Schema: cartografia; Owner: postgres
--

CREATE TRIGGER trg_bloques_poligono BEFORE INSERT OR UPDATE ON cartografia.bloques FOR EACH ROW EXECUTE FUNCTION cartografia.fn_preparar_poligono();


--
-- Name: edificios trg_edificios_bloque; Type: TRIGGER; Schema: cartografia; Owner: postgres
--

CREATE TRIGGER trg_edificios_bloque BEFORE INSERT OR UPDATE ON cartografia.edificios FOR EACH ROW EXECUTE FUNCTION cartografia.fn_asignar_bloque();


--
-- Name: edificios trg_edificios_poligono; Type: TRIGGER; Schema: cartografia; Owner: postgres
--

CREATE TRIGGER trg_edificios_poligono BEFORE INSERT OR UPDATE ON cartografia.edificios FOR EACH ROW EXECUTE FUNCTION cartografia.fn_preparar_poligono();


--
-- Name: espacios trg_espacios_bloque; Type: TRIGGER; Schema: cartografia; Owner: postgres
--

CREATE TRIGGER trg_espacios_bloque BEFORE INSERT OR UPDATE ON cartografia.espacios FOR EACH ROW EXECUTE FUNCTION cartografia.fn_asignar_bloque();


--
-- Name: espacios trg_espacios_poligono; Type: TRIGGER; Schema: cartografia; Owner: postgres
--

CREATE TRIGGER trg_espacios_poligono BEFORE INSERT OR UPDATE ON cartografia.espacios FOR EACH ROW EXECUTE FUNCTION cartografia.fn_preparar_poligono();


--
-- Name: limite_campus trg_limite_poligono; Type: TRIGGER; Schema: cartografia; Owner: postgres
--

CREATE TRIGGER trg_limite_poligono BEFORE INSERT OR UPDATE ON cartografia.limite_campus FOR EACH ROW EXECUTE FUNCTION cartografia.fn_preparar_poligono();


--
-- Name: puntos_interes trg_puntos_fecha; Type: TRIGGER; Schema: cartografia; Owner: postgres
--

CREATE TRIGGER trg_puntos_fecha BEFORE INSERT OR UPDATE ON cartografia.puntos_interes FOR EACH ROW EXECUTE FUNCTION cartografia.fn_fecha_actualizacion();


--
-- Name: vias trg_vias_longitud; Type: TRIGGER; Schema: cartografia; Owner: postgres
--

CREATE TRIGGER trg_vias_longitud BEFORE INSERT OR UPDATE ON cartografia.vias FOR EACH ROW EXECUTE FUNCTION cartografia.fn_preparar_via();


--
-- Name: espacios_catalogo espacios_catalogo_cartografia_espacio_id_fkey; Type: FK CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.espacios_catalogo
    ADD CONSTRAINT espacios_catalogo_cartografia_espacio_id_fkey FOREIGN KEY (cartografia_espacio_id) REFERENCES cartografia.salones_real(id);


--
-- Name: horarios horarios_asignatura_id_fkey; Type: FK CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.horarios
    ADD CONSTRAINT horarios_asignatura_id_fkey FOREIGN KEY (asignatura_id) REFERENCES academico.asignaturas(id) ON DELETE RESTRICT;


--
-- Name: horarios horarios_docente_id_fkey; Type: FK CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.horarios
    ADD CONSTRAINT horarios_docente_id_fkey FOREIGN KEY (docente_id) REFERENCES academico.docentes(id) ON DELETE SET NULL;


--
-- Name: horarios horarios_espacio_id_fkey; Type: FK CONSTRAINT; Schema: academico; Owner: postgres
--

ALTER TABLE ONLY academico.horarios
    ADD CONSTRAINT horarios_espacio_id_fkey FOREIGN KEY (espacio_id) REFERENCES academico.espacios_catalogo(id) ON DELETE RESTRICT;


--
-- Name: edificios edificios_bloque_id_fkey; Type: FK CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.edificios
    ADD CONSTRAINT edificios_bloque_id_fkey FOREIGN KEY (bloque_id) REFERENCES cartografia.bloques(gid) ON DELETE SET NULL;


--
-- Name: espacios espacios_bloque_id_fkey; Type: FK CONSTRAINT; Schema: cartografia; Owner: postgres
--

ALTER TABLE ONLY cartografia.espacios
    ADD CONSTRAINT espacios_bloque_id_fkey FOREIGN KEY (bloque_id) REFERENCES cartografia.bloques(gid) ON DELETE SET NULL;


--
-- PostgreSQL database dump complete
--

\unrestrict ewhXjtmAsSmsSDKDkecRMzlhcvRVrwSWn9X05Kzx9uttNw5co4vGLMEyJLj7vUU

