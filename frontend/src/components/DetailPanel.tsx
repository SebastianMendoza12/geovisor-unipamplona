import { useState } from 'react';

import { featureProperties, pointToLatLng } from '../lib/geo';
import { formatArea, formatNumber, formatPeriodo } from '../lib/format';
import type { HorariosResponse, Selection } from '../types';
import {
  CalendarIcon,
  CheckIcon,
  CloseIcon,
  MapPinIcon,
  SchoolIcon,
} from './Icons';
import { HorarioSemanal } from './HorarioSemanal';
import { LoadingRows, StateMessage } from './StateMessage';

interface DetailPanelProps {
  selection: Selection;
  horarios: HorariosResponse | null;
  loading: boolean;
  error: string | null;
  onClose: () => void;
  onFocus: () => void;
}

export function DetailPanel({
  selection,
  horarios,
  loading,
  error,
  onClose,
  onFocus,
}: DetailPanelProps) {
  const [copiado, setCopiado] = useState(false);

  const copiarCodigo = async (codigo: string) => {
    try {
      await navigator.clipboard.writeText(codigo);
      setCopiado(true);
      window.setTimeout(() => setCopiado(false), 1800);
    } catch {
      setCopiado(false);
    }
  };

  if (selection.kind === 'feature') {
    const { feature } = selection;
    const nombre = String(
      feature.properties.nombre ??
        feature.properties.name ??
        feature.properties.capa_nombre ??
        'Elemento del campus',
    );
    const propiedades = featureProperties(feature);

    return (
      <aside className="gv-detail" aria-label="Detalle del elemento">
        <header className="gv-detail-head">
          <div>
            <span className="gv-detail-kicker">
              {String(feature.properties.capa_nombre ?? 'Capa')}
            </span>
            <h2>{nombre}</h2>
          </div>
          <button
            type="button"
            className="gv-icon-button"
            onClick={onClose}
            aria-label="Cerrar detalle"
          >
            <CloseIcon />
          </button>
        </header>

        <div className="gv-detail-actions">
          <button type="button" className="gv-button gv-button--primary" onClick={onFocus}>
            <MapPinIcon size={16} />
            Centrar en el mapa
          </button>
        </div>

        <section className="gv-detail-section">
          <h3>Información</h3>
          <dl className="gv-properties">
            {propiedades.map((propiedad) => (
              <div key={propiedad.clave}>
                <dt>{propiedad.clave}</dt>
                <dd>{propiedad.valor}</dd>
              </div>
            ))}
          </dl>
        </section>

        <p className="gv-panel-note">
          Para consultar el horario, seleccione un salón en el mapa o búsquelo por
          su código en la pestaña Espacios.
        </p>
      </aside>
    );
  }

  const { espacio } = selection;
  const centro = pointToLatLng(espacio.centro);
  const totalFranjas = horarios?.total ?? espacio.total_horarios;

  return (
    <aside className="gv-detail" aria-label={`Detalle del espacio ${espacio.nomenclatura}`}>
      <header className="gv-detail-head">
        <div>
          <span className="gv-detail-kicker">
            {espacio.tipo_recurso ?? espacio.tipo_cartografia ?? 'Espacio académico'}
          </span>
          <h2>{espacio.nomenclatura}</h2>
          <p className="gv-detail-subtitle">
            {espacio.edificio ?? espacio.edificio_cartografia ?? 'Sin edificio'}
            {espacio.bloque ? ` · Bloque ${espacio.bloque}` : ''}
          </p>
        </div>
        <button
          type="button"
          className="gv-icon-button"
          onClick={onClose}
          aria-label="Cerrar detalle"
        >
          <CloseIcon />
        </button>
      </header>

      <div className="gv-detail-actions">
        <button type="button" className="gv-button gv-button--primary" onClick={onFocus}>
          <MapPinIcon size={16} />
          Centrar en el mapa
        </button>
        <button
          type="button"
          className="gv-button gv-button--ghost"
          onClick={() => copiarCodigo(espacio.nomenclatura)}
        >
          {copiado ? <CheckIcon size={16} /> : null}
          {copiado ? 'Copiado' : 'Copiar código'}
        </button>
      </div>

      <div className="gv-stats">
        <div className="gv-stat">
          <span>Capacidad</span>
          <strong>{formatNumber(espacio.capacidad)}</strong>
          <small>estudiantes</small>
        </div>
        <div className="gv-stat">
          <span>Piso</span>
          <strong>{formatNumber(espacio.piso)}</strong>
          <small>nivel</small>
        </div>
        <div className="gv-stat">
          <span>Área</span>
          <strong>{formatArea(espacio.area_m2)}</strong>
          <small>cartografía</small>
        </div>
        <div className="gv-stat">
          <span>Horario</span>
          <strong>{formatNumber(totalFranjas)}</strong>
          <small>{totalFranjas === 1 ? 'franja' : 'franjas'}</small>
        </div>
      </div>

      <section className="gv-detail-section">
        <h3>Ubicación académica</h3>
        <dl className="gv-properties">
          <div>
            <dt>Periodo</dt>
            <dd>{formatPeriodo(espacio.periodo ?? horarios?.periodo)}</dd>
          </div>
          <div>
            <dt>Bloque</dt>
            <dd>{espacio.bloque ?? '—'}</dd>
          </div>
          <div>
            <dt>Edificio</dt>
            <dd>{espacio.edificio ?? espacio.edificio_cartografia ?? '—'}</dd>
          </div>
          <div>
            <dt>Tipo de espacio</dt>
            <dd>{espacio.tipo_recurso ?? espacio.tipo_cartografia ?? '—'}</dd>
          </div>
          <div>
            <dt>Centro del polígono</dt>
            <dd>
              {centro
                ? `${centro[0].toFixed(5)}, ${centro[1].toFixed(5)}`
                : 'Sin geometría'}
            </dd>
          </div>
        </dl>
      </section>

      <section className="gv-detail-section">
        <h3>
          <CalendarIcon size={15} />
          Horario semanal
        </h3>
        {error ? (
          <StateMessage
            tone="error"
            title="No se pudo cargar el horario"
            description={error}
          />
        ) : loading ? (
          <LoadingRows rows={3} />
        ) : (
          <HorarioSemanal
            items={horarios?.items ?? []}
            periodo={horarios?.periodo ?? espacio.periodo}
            mensaje={horarios?.mensaje ?? null}
          />
        )}
      </section>

      <footer className="gv-detail-footer">
        <SchoolIcon size={15} />
        <span>
          Vinculado a cartografía por el identificador{' '}
          {espacio.cartografia_espacio_id ?? '—'}.
        </span>
      </footer>
    </aside>
  );
}
