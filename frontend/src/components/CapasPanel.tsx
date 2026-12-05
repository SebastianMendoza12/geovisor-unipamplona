import { layerColor } from '../lib/layers';
import type { CapaInfo } from '../types';
import { LayersIcon } from './Icons';
import { LoadingRows, StateMessage } from './StateMessage';

interface CapasPanelProps {
  catalogo: CapaInfo[];
  activeLayers: Set<string>;
  loading: boolean;
  totalRegistros: number;
  onToggle: (capaId: string) => void;
  onSetAll: (active: boolean) => void;
}

export function CapasPanel({
  catalogo,
  activeLayers,
  loading,
  totalRegistros,
  onToggle,
  onSetAll,
}: CapasPanelProps) {
  const grupos = new Map<string, CapaInfo[]>();
  for (const capa of catalogo) {
    const existentes = grupos.get(capa.grupo) ?? [];
    existentes.push(capa);
    grupos.set(capa.grupo, existentes);
  }

  const todasActivas = catalogo.length > 0 && activeLayers.size === catalogo.length;

  return (
    <div className="gv-panel-body">
      <div className="gv-layers-summary">
        <div>
          <strong>{catalogo.length} capas</strong>
          <span>{totalRegistros.toLocaleString('es-CO')} registros con geometría</span>
        </div>
        <div className="gv-layers-actions">
          <button
            type="button"
            className="gv-button gv-button--ghost gv-button--small"
            onClick={() => onSetAll(!todasActivas)}
            disabled={loading || catalogo.length === 0}
          >
            {todasActivas ? 'Ocultar todas' : 'Mostrar todas'}
          </button>
        </div>
      </div>

      {loading ? (
        <LoadingRows rows={6} />
      ) : catalogo.length === 0 ? (
        <StateMessage
          icon={<LayersIcon size={22} />}
          title="No hay capas disponibles"
          description="Verifique que la API esté conectada y que la base de datos tenga las capas reales cargadas."
        />
      ) : (
        <div className="gv-layer-groups">
          {[...grupos.entries()].map(([grupo, capas]) => (
            <section className="gv-layer-group" key={grupo}>
              <h3>{grupo}</h3>
              <ul>
                {capas.map((capa) => {
                  const activa = activeLayers.has(capa.id);
                  return (
                    <li key={capa.id}>
                      <button
                        type="button"
                        className={`gv-layer-row ${activa ? 'is-active' : ''}`}
                        onClick={() => onToggle(capa.id)}
                        role="switch"
                        aria-checked={activa}
                      >
                        <span
                          className="gv-layer-swatch"
                          style={{ backgroundColor: layerColor(capa.id) }}
                          aria-hidden="true"
                        />
                        <span className="gv-layer-info">
                          <strong>{capa.nombre}</strong>
                          <span>{capa.descripcion}</span>
                          <small>
                            {capa.tipo_geometria} · {capa.registros ?? 0} registros
                          </small>
                        </span>
                        <span className="gv-switch" aria-hidden="true">
                          <span />
                        </span>
                      </button>
                    </li>
                  );
                })}
              </ul>
            </section>
          ))}
        </div>
      )}

      <p className="gv-panel-note">
        Las capas demo/legacy no se muestran: la API entrega únicamente el
        levantamiento real del campus.
      </p>
    </div>
  );
}
