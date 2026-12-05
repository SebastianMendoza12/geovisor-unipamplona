import type { FormEvent } from 'react';

import { formatTime } from '../lib/format';
import type { Horario, HorarioFiltros, HorariosResponse } from '../types';
import { CalendarIcon, ChevronRightIcon, SearchIcon, UserIcon } from './Icons';
import { LoadingRows, StateMessage } from './StateMessage';

interface HorariosPanelProps {
  filtros: HorarioFiltros;
  onChange: (patch: Partial<HorarioFiltros>) => void;
  onSubmit: () => void;
  onClear: () => void;
  results: HorariosResponse | null;
  loading: boolean;
  error: string | null;
  selectedNomenclatura: string | null;
  onSelectHorario: (horario: Horario) => void;
}

const DIAS = ['', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado'];

export function HorariosPanel({
  filtros,
  onChange,
  onSubmit,
  onClear,
  results,
  loading,
  error,
  selectedNomenclatura,
  onSelectHorario,
}: HorariosPanelProps) {
  const hayFiltros =
    Boolean(filtros.asignatura.trim()) ||
    Boolean(filtros.docente.trim()) ||
    Boolean(filtros.dia);

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    onSubmit();
  };

  return (
    <div className="gv-panel-body">
      <form className="gv-form" onSubmit={handleSubmit}>
        <label className="gv-field">
          <span>
            <CalendarIcon size={14} /> Asignatura
          </span>
          <input
            type="search"
            value={filtros.asignatura}
            onChange={(event) => onChange({ asignatura: event.target.value })}
            placeholder="Ej. Base de datos"
          />
        </label>

        <label className="gv-field">
          <span>
            <UserIcon size={14} /> Docente
          </span>
          <input
            type="search"
            value={filtros.docente}
            onChange={(event) => onChange({ docente: event.target.value })}
            placeholder="Nombre del docente"
          />
        </label>

        <label className="gv-field">
          <span>Día</span>
          <select
            value={filtros.dia}
            onChange={(event) => onChange({ dia: event.target.value })}
          >
            {DIAS.map((dia) => (
              <option key={dia || 'todos'} value={dia}>
                {dia || 'Todos los días'}
              </option>
            ))}
          </select>
        </label>

        <div className="gv-form-actions">
          <button type="submit" className="gv-button gv-button--primary" disabled={loading}>
            <SearchIcon size={16} />
            {loading ? 'Buscando…' : 'Buscar horarios'}
          </button>
          {hayFiltros || results ? (
            <button type="button" className="gv-button gv-button--ghost" onClick={onClear}>
              Limpiar
            </button>
          ) : null}
        </div>
      </form>

      <div className="gv-section-head">
        <span>Franjas encontradas</span>
        <span className="gv-section-count">
          {loading ? '…' : results ? `${results.total} franjas` : 'Sin consulta'}
        </span>
      </div>

      {error ? (
        <StateMessage
          tone="error"
          title="No se pudo consultar el horario"
          description={error}
        />
      ) : loading ? (
        <LoadingRows rows={4} />
      ) : !results ? (
        <StateMessage
          icon={<CalendarIcon size={22} />}
          title="Consulte un horario"
          description="Busque por asignatura o docente, o seleccione un día para ver las franjas del periodo actual."
        />
      ) : results.items.length === 0 ? (
        <StateMessage
          icon={<CalendarIcon size={22} />}
          title="Sin horarios"
          description={
            results.mensaje ??
            'No se encontraron franjas para los filtros seleccionados.'
          }
        />
      ) : (
        <ul className="gv-schedule-list">
          {results.items.map((horario, index) => {
            const activo =
              selectedNomenclatura?.toUpperCase() === horario.espacio.toUpperCase();
            return (
              <li key={`${horario.espacio}-${horario.dia}-${horario.hora_inicio}-${index}`}>
                <button
                  type="button"
                  className={`gv-schedule-row ${activo ? 'is-active' : ''}`}
                  onClick={() => onSelectHorario(horario)}
                >
                  <span className="gv-schedule-time">
                    <strong>{formatTime(horario.hora_inicio)}</strong>
                    <small>{formatTime(horario.hora_fin)}</small>
                    <em>{horario.dia}</em>
                  </span>
                  <span className="gv-schedule-info">
                    <strong>{horario.asignatura}</strong>
                    {horario.docente ? <span>{horario.docente}</span> : null}
                    <span className="gv-schedule-tags">
                      <span className="gv-tag">{horario.espacio}</span>
                      {horario.grupo ? <span className="gv-tag">Grupo {horario.grupo}</span> : null}
                      {horario.bloque ? <span className="gv-tag">Bloque {horario.bloque}</span> : null}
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
