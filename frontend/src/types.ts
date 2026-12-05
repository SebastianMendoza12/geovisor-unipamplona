import type { Feature, Geometry, Point } from 'geojson';

/** Metadatos de una capa entregada por el catálogo del backend. */
export interface CapaInfo {
  id: string;
  nombre: string;
  descripcion: string;
  grupo: string;
  tipo_geometria: string;
  propiedades: string[];
  demo: boolean;
  registros: number | null;
}

export interface CapasCatalogoResponse {
  total_capas: number;
  total_registros: number;
  capas: CapaInfo[];
}

export interface CapaFeature extends Feature<Geometry, Record<string, unknown>> {
  properties: {
    capa: string;
    capa_nombre: string;
    capa_grupo: string;
    [key: string]: unknown;
  };
}

export interface CapaFeatureCollection {
  type: 'FeatureCollection';
  capas: string[];
  total_features: number;
  features: CapaFeature[];
}

/** Espacio del catálogo académico enriquecido con cartografía. */
export interface Espacio {
  id: number;
  nomenclatura: string;
  edificio: string | null;
  tipo_recurso: string | null;
  capacidad: number | null;
  periodo: string | null;
  cartografia_espacio_id: number | null;
  bloque: string | null;
  edificio_cartografia: string | null;
  piso: number | null;
  tipo_cartografia: string | null;
  area_m2: number | null;
  total_horarios: number;
  geometria: Geometry | null;
  centro: Point | null;
}

export interface EspaciosResponse {
  total: number;
  items: Espacio[];
}

export interface Horario {
  espacio: string;
  edificio: string | null;
  tipo_recurso: string | null;
  capacidad: number | null;
  codigo_asignatura: string | null;
  asignatura: string;
  docente: string | null;
  dia: string;
  hora_inicio: string;
  hora_fin: string;
  grupo: string | null;
  periodo: string;
  cartografia_espacio_id: number | null;
  bloque: string | null;
  piso: number | null;
  geometria: Geometry | null;
  centro: Point | null;
}

export interface HorariosResponse {
  total: number;
  periodo: string | null;
  periodos_disponibles: string[];
  espacio_encontrado: boolean | null;
  mensaje: string | null;
  items: Horario[];
}

export interface SaludResponse {
  estado: string;
  aplicacion: string;
  base_de_datos: string;
  postgis: string;
  srid_almacenamiento: number;
  srid_disponible: boolean;
  srid_salida: number;
}

export type ApiStatus = 'checking' | 'online' | 'offline';

export type SidebarTab = 'espacios' | 'horarios' | 'capas';

export type MobilePanel = 'sidebar' | null;

export interface MapFocus {
  lat: number;
  lng: number;
  zoom: number;
  key: number;
  /** Desplazamiento en píxeles para que el punto no quede bajo el panel. */
  offsetX?: number;
  offsetY?: number;
}

export interface HorarioFiltros {
  asignatura: string;
  docente: string;
  dia: string;
}

export type Selection =
  | { kind: 'espacio'; espacio: Espacio }
  | { kind: 'feature'; feature: CapaFeature };
