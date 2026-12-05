import { useState } from 'react';

import { layerColor } from '../lib/layers';
import type { CapaInfo } from '../types';
import { ChevronRightIcon, LayersIcon } from './Icons';

interface MapLegendProps {
  catalogo: CapaInfo[];
  activeLayers: Set<string>;
}

export function MapLegend({ catalogo, activeLayers }: MapLegendProps) {
  const [abierta, setAbierta] = useState(true);
  const capas = catalogo.filter((capa) => activeLayers.has(capa.id));

  if (capas.length === 0) {
    return null;
  }

  return (
    <div className={`gv-map-legend ${abierta ? 'is-open' : ''}`}>
      <button
        type="button"
        className="gv-legend-toggle"
        onClick={() => setAbierta((valor) => !valor)}
        aria-expanded={abierta}
      >
        <LayersIcon size={15} />
        <span>Leyenda</span>
        <span className="gv-legend-count">{capas.length}</span>
        <ChevronRightIcon
          size={14}
          className={`gv-legend-chevron ${abierta ? 'is-open' : ''}`}
        />
      </button>
      {abierta ? (
        <ul className="gv-legend-list">
          {capas.map((capa) => (
            <li key={capa.id}>
              <span
                className="gv-legend-dot"
                style={{ backgroundColor: layerColor(capa.id) }}
                aria-hidden="true"
              />
              <span>{capa.nombre}</span>
              <small>{capa.registros ?? 0}</small>
            </li>
          ))}
        </ul>
      ) : null}
    </div>
  );
}
