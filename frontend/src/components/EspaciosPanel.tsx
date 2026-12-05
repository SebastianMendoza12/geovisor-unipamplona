import type { Espacio } from '../types';
import { ChevronRightIcon, SearchIcon, SchoolIcon } from './Icons';
import { LoadingRows, StateMessage } from './StateMessage';

interface EspaciosPanelProps {
  query: string;
  onQueryChange: (query: string) => void;
  results: Espacio[];
  total: number;
  loading: boolean;
  error: string | null;
  selectedId: number | null;
  onSelect: (espacio: Espacio) => void;
}

const SUGERENCIAS = [
  { etiqueta: 'Todos', valor: '' },
  { etiqueta: 'Bloque MF', valor: 'MF' },
  { etiqueta: 'Aulas', valor: 'aula' },
  { etiqueta: 'Laboratorios', valor: 'laboratorio' },
];

export function EspaciosPanel({
  query,
  onQueryChange,
  results,
  total,
  loading,
  error,
  selectedId,
  onSelect,
}: EspaciosPanelProps) {
  return (
    <div className="gv-panel-body">
      <div className="gv-search">
        <SearchIcon size={17} />
        <input
          type="search"
          value={query}
          onChange={(event) => onQueryChange(event.target.value)}
          placeholder="Buscar salón, bloque o edificio…"
          aria-label="Buscar espacios"
        />
        {query ? (
          <button
            type="button"
            className="gv-search-clear"
            onClick={() => onQueryChange('')}
            aria-label="Limpiar búsqueda"
          >
            ×
          </button>
        ) : null}
      </div>

      <div className="gv-chips" aria-label="Búsquedas rápidas">
        {SUGERENCIAS.map((sugerencia) => {
          const activa = query.toLowerCase() === sugerencia.valor.toLowerCase();
          return (
            <button
              type="button"
              key={sugerencia.etiqueta}
              className={`gv-chip ${activa ? 'is-active' : ''}`}
              onClick={() => onQueryChange(sugerencia.valor)}
              aria-pressed={activa}
            >
              {sugerencia.etiqueta}
            </button>
          );
        })}
      </div>

      <div className="gv-section-head">
        <span>Espacios académicos</span>
        <span className="gv-section-count">
          {loading ? '…' : `${total} ${total === 1 ? 'resultado' : 'resultados'}`}
        </span>
      </div>

      {error ? (
        <StateMessage
          tone="error"
          title="No se pudieron cargar los espacios"
          description={error}
        />
      ) : loading ? (
        <LoadingRows rows={5} />
      ) : results.length === 0 ? (
        <StateMessage
          icon={<SchoolIcon size={22} />}
          title="Sin espacios para esta búsqueda"
          description="Pruebe con un código como MF107, un bloque o el nombre de un edificio."
        />
      ) : (
        <ul className="gv-result-list">
          {results.map((espacio) => {
            const activo = selectedId === espacio.id;
            const ubicacion =
              espacio.edificio ??
              espacio.edificio_cartografia ??
              espacio.bloque ??
              'Sin edificio';
            return (
              <li key={espacio.id}>
                <button
                  type="button"
                  className={`gv-result ${activo ? 'is-active' : ''}`}
                  onClick={() => onSelect(espacio)}
                  aria-current={activo ? 'true' : undefined}
                >
                  <span className="gv-result-icon" aria-hidden="true">
                    <SchoolIcon size={18} />
                  </span>
                  <span className="gv-result-main">
                    <span className="gv-result-title">
                      <strong>{espacio.nomenclatura}</strong>
                      {espacio.total_horarios > 0 ? (
                        <span className="gv-badge">
                          {espacio.total_horarios}{' '}
                          {espacio.total_horarios === 1 ? 'franja' : 'franjas'}
                        </span>
                      ) : (
                        <span className="gv-badge gv-badge--muted">Sin horario</span>
                      )}
                    </span>
                    <span className="gv-result-meta">
                      {espacio.tipo_recurso ?? 'Espacio'} · {ubicacion}
                    </span>
                  </span>
                  <ChevronRightIcon size={16} />
                </button>
              </li>
            );
          })}
        </ul>
      )}
    </div>
  );
}
