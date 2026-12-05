import type { ApiStatus, SidebarTab } from '../types';
import {
  LayersIcon,
  MapPinIcon,
  RefreshIcon,
  SearchIcon,
} from './Icons';

interface HeaderProps {
  apiStatus: ApiStatus;
  periodo: string | null;
  periodos: string[];
  onPeriodoChange: (periodo: string) => void;
  onOpenSidebar: (tab: SidebarTab) => void;
  onRefresh: () => void;
  refreshing: boolean;
}

const STATUS_LABEL: Record<ApiStatus, string> = {
  checking: 'Conectando…',
  online: 'API conectada',
  offline: 'API sin conexión',
};

export function Header({
  apiStatus,
  periodo,
  periodos,
  onPeriodoChange,
  onOpenSidebar,
  onRefresh,
  refreshing,
}: HeaderProps) {
  return (
    <header className="gv-header">
      <div className="gv-brand">
        <span className="gv-brand-mark" aria-hidden="true">
          <MapPinIcon size={22} />
        </span>
        <span className="gv-brand-text">
          <strong>Geovisor Campus</strong>
          <small>Universidad de Pamplona</small>
        </span>
      </div>

      <div className="gv-header-meta">
        <span className={`gv-status gv-status--${apiStatus}`}>
          <span className="gv-status-dot" aria-hidden="true" />
          {STATUS_LABEL[apiStatus]}
        </span>

        {periodos.length > 1 ? (
          <label className="gv-period-select">
            <span>Periodo</span>
            <select
              value={periodo ?? ''}
              onChange={(event) => onPeriodoChange(event.target.value)}
            >
              {periodos.map((item) => (
                <option key={item} value={item}>
                  {item}
                </option>
              ))}
            </select>
          </label>
        ) : (
          <span className="gv-period-chip">
            {periodo ? `Periodo ${periodo}` : 'Sin periodos'}
          </span>
        )}
      </div>

      <div className="gv-header-actions">
        <button
          type="button"
          className="gv-icon-button gv-mobile-only"
          onClick={() => onOpenSidebar('espacios')}
          aria-label="Buscar espacios"
          title="Buscar espacios"
        >
          <SearchIcon />
        </button>
        <button
          type="button"
          className="gv-icon-button gv-mobile-only"
          onClick={() => onOpenSidebar('capas')}
          aria-label="Abrir capas"
          title="Abrir capas"
        >
          <LayersIcon />
        </button>
        <button
          type="button"
          className="gv-icon-button"
          onClick={onRefresh}
          disabled={refreshing}
          aria-label="Actualizar datos"
          title="Actualizar datos"
        >
          <RefreshIcon className={refreshing ? 'gv-spin' : undefined} />
        </button>
      </div>
    </header>
  );
}
