import type { ReactNode } from 'react';

import type { SaludResponse, SidebarTab } from '../types';
import {
  CalendarIcon,
  CloseIcon,
  LayersIcon,
  SearchIcon,
} from './Icons';

interface SidebarProps {
  tab: SidebarTab;
  onTabChange: (tab: SidebarTab) => void;
  onClose: () => void;
  salud: SaludResponse | null;
  children: ReactNode;
}

const TABS: Array<{
  id: SidebarTab;
  etiqueta: string;
  icono: ReactNode;
}> = [
  { id: 'espacios', etiqueta: 'Espacios', icono: <SearchIcon size={16} /> },
  { id: 'horarios', etiqueta: 'Horarios', icono: <CalendarIcon size={16} /> },
  { id: 'capas', etiqueta: 'Capas', icono: <LayersIcon size={16} /> },
];

export function Sidebar({
  tab,
  onTabChange,
  onClose,
  salud,
  children,
}: SidebarProps) {
  return (
    <aside className="gv-sidebar" aria-label="Panel de búsqueda y capas">
      <div className="gv-sidebar-top">
        <nav className="gv-tabs" aria-label="Secciones">
          {TABS.map((item) => (
            <button
              type="button"
              key={item.id}
              className={`gv-tab ${tab === item.id ? 'is-active' : ''}`}
              onClick={() => onTabChange(item.id)}
              aria-selected={tab === item.id}
              role="tab"
            >
              {item.icono}
              {item.etiqueta}
            </button>
          ))}
        </nav>
        <button
          type="button"
          className="gv-icon-button gv-mobile-only"
          onClick={onClose}
          aria-label="Cerrar panel"
        >
          <CloseIcon />
        </button>
      </div>

      <div className="gv-sidebar-content">{children}</div>

      <footer className="gv-sidebar-footer">
        <span className={`gv-status gv-status--${salud ? 'online' : 'checking'}`}>
          <span className="gv-status-dot" aria-hidden="true" />
          {salud ? 'Base de datos conectada' : 'Conectando con la base…'}
        </span>
        <span>
          {salud
            ? `PostGIS ${salud.postgis.split(' ')[0]} · EPSG ${salud.srid_almacenamiento} → ${salud.srid_salida}`
            : 'Verificando PostGIS y SRID'}
        </span>
      </footer>
    </aside>
  );
}
