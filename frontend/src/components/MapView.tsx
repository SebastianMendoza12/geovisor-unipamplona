import type { Feature, FeatureCollection, Geometry } from 'geojson';
import { circleMarker, geoJSON, type Layer, type Path } from 'leaflet';
import { useEffect, useMemo, useRef } from 'react';
import {
  CircleMarker,
  GeoJSON,
  MapContainer,
  ScaleControl,
  TileLayer,
  Tooltip,
  ZoomControl,
  useMap,
} from 'react-leaflet';

import { escapeHtml, geometryCenter, pointToLatLng } from '../lib/geo';
import {
  getFeatureDescription,
  getFeatureLabel,
  LAYER_ORDER,
  pointStyleForLayer,
  styleForLayer,
} from '../lib/layers';
import type { CapaFeature, MapFocus, Selection } from '../types';

interface MapViewProps {
  features: CapaFeature[];
  activeLayers: Set<string>;
  selection: Selection | null;
  focus: MapFocus | null;
  onFeatureClick: (feature: CapaFeature) => void;
}

const CENTRO_CAMPUS: [number, number] = [7.38584, -72.64911];

const HIGHLIGHT_STYLE = {
  color: '#ea580c',
  weight: 3,
  opacity: 1,
  fillColor: '#fb923c',
  fillOpacity: 0.22,
  dashArray: '6 4',
};

function MapFocusHandler({ focus }: { focus: MapFocus | null }) {
  const map = useMap();

  useEffect(() => {
    if (!focus) {
      return;
    }
    const punto = map.project([focus.lat, focus.lng], focus.zoom);
    const centro = map.unproject(
      punto.add([focus.offsetX ?? 0, focus.offsetY ?? 0]),
      focus.zoom,
    );
    map.flyTo(centro, focus.zoom, { duration: 0.9 });
  }, [focus, map]);

  return null;
}

function FitCampus({ features }: { features: CapaFeature[] }) {
  const map = useMap();
  const ajustado = useRef(false);

  useEffect(() => {
    if (ajustado.current) {
      return;
    }
    const campus = features.filter(
      (feature) => feature.properties.capa === 'campus',
    );
    if (campus.length === 0) {
      return;
    }

    const bounds = geoJSON({
      type: 'FeatureCollection',
      features: campus,
    } as FeatureCollection<Geometry, Record<string, unknown>>).getBounds();

    if (bounds.isValid()) {
      map.fitBounds(bounds, { padding: [28, 28] });
      ajustado.current = true;
    }
  }, [features, map]);

  return null;
}

function buildSelectionFeature(
  selection: Selection | null,
): Feature<Geometry, Record<string, unknown>> | null {
  if (!selection) {
    return null;
  }
  if (selection.kind === 'feature') {
    return selection.feature;
  }
  const { espacio } = selection;
  if (!espacio.geometria) {
    return null;
  }
  return {
    type: 'Feature',
    id: espacio.id,
    geometry: espacio.geometria,
    properties: { nomenclatura: espacio.nomenclatura },
  };
}

function selectionCenter(selection: Selection | null): [number, number] | null {
  if (!selection) {
    return null;
  }
  if (selection.kind === 'feature') {
    return geometryCenter(selection.feature.geometry);
  }
  return (
    pointToLatLng(selection.espacio.centro) ??
    geometryCenter(selection.espacio.geometria)
  );
}

export function MapView({
  features,
  activeLayers,
  selection,
  focus,
  onFeatureClick,
}: MapViewProps) {
  const porCapa = useMemo(() => {
    const mapa = new Map<string, CapaFeature[]>();
    for (const feature of features) {
      const capa = String(feature.properties.capa ?? '');
      if (!capa) {
        continue;
      }
      const existentes = mapa.get(capa) ?? [];
      existentes.push(feature);
      mapa.set(capa, existentes);
    }
    return mapa;
  }, [features]);

  const capasOrdenadas = useMemo(() => {
    const ids = [...porCapa.keys()];
    return ids.sort((a, b) => {
      const posicionA = LAYER_ORDER.indexOf(a as (typeof LAYER_ORDER)[number]);
      const posicionB = LAYER_ORDER.indexOf(b as (typeof LAYER_ORDER)[number]);
      return (
        (posicionA === -1 ? LAYER_ORDER.length : posicionA) -
        (posicionB === -1 ? LAYER_ORDER.length : posicionB)
      );
    });
  }, [porCapa]);

  const selectionFeature = buildSelectionFeature(selection);
  const centroSeleccion = selectionCenter(selection);

  const selectionData: FeatureCollection<Geometry, Record<string, unknown>> | null =
    selectionFeature
      ? { type: 'FeatureCollection', features: [selectionFeature] }
      : null;

  const etiquetaSeleccion =
    selection?.kind === 'espacio'
      ? selection.espacio.nomenclatura
      : selection?.kind === 'feature'
        ? getFeatureLabel(selection.feature)
        : '';

  const handleEachFeature = (layerId: string) => {
    return (feature: Feature<Geometry, unknown> | undefined, layer: Layer) => {
      if (!feature) {
        return;
      }
      const capaFeature = feature as CapaFeature;
      const etiqueta = escapeHtml(getFeatureLabel(capaFeature));
      const descripcion = escapeHtml(getFeatureDescription(capaFeature));
      layer.bindTooltip(
        `<strong>${etiqueta}</strong>${
          descripcion ? `<span>${descripcion}</span>` : ''
        }`,
        {
          sticky: true,
          direction: 'top',
          className: 'gv-map-tooltip',
          opacity: 1,
        },
      );
      layer.on('click', () => onFeatureClick(capaFeature));
      if (layerId === 'salones') {
        const path = layer as Path;
        path.on('mouseover', () => path.setStyle({ weight: 3 }));
        path.on('mouseout', () => path.setStyle(styleForLayer(layerId)));
      }
    };
  };

  return (
    <div className="gv-map">
      <MapContainer
        center={CENTRO_CAMPUS}
        zoom={17}
        minZoom={14}
        maxZoom={20}
        zoomControl={false}
        className="gv-map-canvas"
      >
        <TileLayer
          url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
          attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
          maxZoom={20}
        />

        {capasOrdenadas.map((capaId) => {
          if (!activeLayers.has(capaId)) {
            return null;
          }
          const capaFeatures = porCapa.get(capaId) ?? [];
          if (capaFeatures.length === 0) {
            return null;
          }
          return (
            <GeoJSON
              key={capaId}
              data={
                {
                  type: 'FeatureCollection',
                  features: capaFeatures,
                } as FeatureCollection<Geometry, Record<string, unknown>>
              }
              style={() => styleForLayer(capaId)}
              pointToLayer={(_feature, latlng) =>
                circleMarker(latlng, pointStyleForLayer(capaId))
              }
              onEachFeature={handleEachFeature(capaId)}
            />
          );
        })}

        {selectionData ? (
          <GeoJSON
            key={`selection-${etiquetaSeleccion}`}
            data={selectionData}
            style={() => HIGHLIGHT_STYLE}
            pointToLayer={(_feature, latlng) =>
              circleMarker(latlng, {
                radius: 10,
                color: '#ffffff',
                weight: 3,
                fillColor: '#ea580c',
                fillOpacity: 1,
              })
            }
            interactive={false}
          />
        ) : null}

        {centroSeleccion && etiquetaSeleccion ? (
          <CircleMarker
            center={centroSeleccion}
            radius={5}
            pathOptions={{
              color: '#ffffff',
              weight: 2,
              fillColor: '#ea580c',
              fillOpacity: 1,
            }}
          >
            <Tooltip permanent direction="top" offset={[0, -8]} className="gv-map-label">
              {etiquetaSeleccion}
            </Tooltip>
          </CircleMarker>
        ) : null}

        <ZoomControl position="bottomright" />
        <ScaleControl position="bottomright" imperial={false} />
        <MapFocusHandler focus={focus} />
        <FitCampus features={features} />
      </MapContainer>
    </div>
  );
}
