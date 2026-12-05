import type { Feature, Geometry, Position } from 'geojson';

import type { CapaFeature } from '../types';

/** Escapa texto antes de insertarlo como HTML en tooltips de Leaflet. */
export function escapeHtml(value: unknown): string {
  return String(value ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

function visitPositions(
  coordinates: unknown,
  visit: (position: Position) => void,
): void {
  if (!Array.isArray(coordinates) || coordinates.length === 0) {
    return;
  }

  if (typeof coordinates[0] === 'number') {
    visit(coordinates as Position);
    return;
  }

  for (const item of coordinates) {
    visitPositions(item, visit);
  }
}

/**
 * Calcula un centro aproximado de una geometría GeoJSON.
 * Devuelve `[latitud, longitud]`, el orden que espera Leaflet.
 */
export function geometryCenter(geometry: Geometry | null): [number, number] | null {
  if (!geometry) {
    return null;
  }

  let minLng = Number.POSITIVE_INFINITY;
  let minLat = Number.POSITIVE_INFINITY;
  let maxLng = Number.NEGATIVE_INFINITY;
  let maxLat = Number.NEGATIVE_INFINITY;
  let encontrado = false;

  const visitar = (posicion: Position) => {
    const [lng, lat] = posicion;
    if (!Number.isFinite(lng) || !Number.isFinite(lat)) {
      return;
    }
    encontrado = true;
    minLng = Math.min(minLng, lng);
    maxLng = Math.max(maxLng, lng);
    minLat = Math.min(minLat, lat);
    maxLat = Math.max(maxLat, lat);
  };

  const recorrer = (item: Geometry | null) => {
    if (!item) {
      return;
    }
    if (item.type === 'GeometryCollection') {
      for (const geometria of item.geometries) {
        recorrer(geometria);
      }
      return;
    }
    visitPositions(item.coordinates, visitar);
  };

  recorrer(geometry);

  if (!encontrado) {
    return null;
  }

  return [(minLat + maxLat) / 2, (minLng + maxLng) / 2];
}

export function featureCenter(
  feature: Feature<Geometry, Record<string, unknown>> | CapaFeature,
): [number, number] | null {
  return geometryCenter(feature.geometry);
}

/** Extrae un centro `[lat, lng]` de un GeoJSON Point de la API. */
export function pointToLatLng(
  geometry: Geometry | null,
): [number, number] | null {
  if (!geometry || geometry.type !== 'Point') {
    return null;
  }
  const [lng, lat] = geometry.coordinates;
  if (!Number.isFinite(lng) || !Number.isFinite(lat)) {
    return null;
  }
  return [lat, lng];
}

/** Convierte las propiedades de una feature en pares legibles para la UI. */
function etiquetaPropiedad(clave: string): string {
  const texto = clave.replaceAll('_', ' ').trim();
  if (!texto) {
    return clave;
  }
  return texto.charAt(0).toUpperCase() + texto.slice(1);
}

export function featureProperties(
  feature: CapaFeature,
): Array<{ clave: string; valor: string }> {
  return Object.entries(feature.properties)
    .filter(([clave]) => !clave.startsWith('capa'))
    .map(([clave, valor]) => ({
      clave: etiquetaPropiedad(clave),
      valor:
        valor === null || valor === undefined || valor === ''
          ? '—'
          : String(valor),
    }));
}
