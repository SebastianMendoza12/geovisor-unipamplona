import type { PathOptions } from 'leaflet';

import type { CapaFeature } from '../types';

/** Orden de dibujo: las capas base primero y los puntos encima. */
export const LAYER_ORDER = [
  'campus',
  'zonas_verdes',
  'deportes',
  'vias',
  'senderos',
  'edificios',
  'salones',
  'puntos_interes',
] as const;

export const LAYER_COLORS: Record<string, string> = {
  campus: '#0f766e',
  zonas_verdes: '#2f855a',
  deportes: '#d97706',
  vias: '#475569',
  senderos: '#8b5e34',
  edificios: '#64748b',
  salones: '#eab308',
  puntos_interes: '#2563eb',
};

export function layerColor(layerId: string): string {
  return LAYER_COLORS[layerId] ?? '#0f766e';
}

export function styleForLayer(layerId: string): PathOptions {
  switch (layerId) {
    case 'campus':
      return {
        color: '#0f766e',
        weight: 2,
        fillColor: '#0f766e',
        fillOpacity: 0.05,
      };
    case 'zonas_verdes':
      return {
        color: '#276749',
        weight: 1.5,
        fillColor: '#48bb78',
        fillOpacity: 0.32,
      };
    case 'deportes':
      return {
        color: '#b45309',
        weight: 1.5,
        fillColor: '#f59e0b',
        fillOpacity: 0.38,
      };
    case 'vias':
      return {
        color: '#475569',
        weight: 3,
        opacity: 0.8,
        dashArray: '8 5',
      };
    case 'senderos':
      return {
        color: '#8b5e34',
        weight: 3,
        opacity: 0.9,
      };
    case 'edificios':
      return {
        color: '#334155',
        weight: 1.4,
        fillColor: '#cbd5e1',
        fillOpacity: 0.62,
      };
    case 'salones':
      return {
        color: '#a16207',
        weight: 1.6,
        fillColor: '#facc15',
        fillOpacity: 0.72,
      };
    case 'puntos_interes':
      return {
        color: '#1d4ed8',
        weight: 2,
        fillColor: '#3b82f6',
        fillOpacity: 0.85,
      };
    default:
      return {
        color: '#0f766e',
        weight: 1.5,
        fillOpacity: 0.35,
      };
  }
}

export function pointStyleForLayer(layerId: string): PathOptions & { radius: number } {
  return {
    ...styleForLayer(layerId),
    radius: layerId === 'puntos_interes' ? 6 : 7,
  };
}

export function getFeatureLabel(feature: CapaFeature): string {
  const properties = feature.properties;
  const valor =
    properties.nomenclatu ??
    properties.nombre ??
    properties.name ??
    properties.codigo ??
    properties.categoria ??
    properties.capa_nombre;

  return String(valor ?? 'Sin nombre');
}

export function getFeatureDescription(feature: CapaFeature): string {
  const properties = feature.properties;
  const parts = [
    properties.tipo,
    properties.tipo_via,
    properties.categoria,
    properties.material,
    properties.estado,
  ].filter((value) => typeof value === 'string' && value.trim());

  return parts.length ? parts.join(' · ') : String(properties.capa_nombre ?? '');
}
