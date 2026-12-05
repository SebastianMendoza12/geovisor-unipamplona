import { formatTime } from '../lib/format';
import type { Horario } from '../types';
import { CalendarIcon } from './Icons';
import { StateMessage } from './StateMessage';

interface HorarioSemanalProps {
  items: Horario[];
  periodo: string | null;
  mensaje: string | null;
}

const DIAS = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado'];

const PALETA = [
  '#0f766e',
  '#b45309',
  '#7c3aed',
  '#be123c',
  '#0369a1',
  '#4d7c0f',
  '#a21caf',
];

function colorAsignatura(asignatura: string): string {
  let hash = 0;
  for (let index = 0; index < asignatura.length; index += 1) {
    hash = (hash * 31 + asignatura.charCodeAt(index)) % 997;
  }
  return PALETA[hash % PALETA.length];
}

function normalizarDia(dia: string): string {
  return dia
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .trim()
    .toLowerCase();
}

interface BloqueHorario {
  inicio: string;
  fin: string;
  asignatura: string;
  docente: string | null;
  grupo: string | null;
  bloque: string | null;
  codigo_asignatura: string | null;
}

/**
 * Une franjas consecutivas de la misma asignatura, docente y grupo.
 * La base registra una fila por hora; mostrarlas juntas mejora la lectura.
 */
function agruparConsecutivas(items: Horario[]): BloqueHorario[] {
  const ordenadas = [...items].sort((a, b) =>
    a.hora_inicio.localeCompare(b.hora_inicio),
  );
  const bloques: BloqueHorario[] = [];

  for (const item of ordenadas) {
    const anterior = bloques.at(-1);
    const mismaClase =
      anterior &&
      anterior.asignatura === item.asignatura &&
      anterior.docente === item.docente &&
      anterior.grupo === item.grupo &&
      anterior.bloque === item.bloque;

    if (mismaClase && anterior.fin === item.hora_inicio) {
      anterior.fin = item.hora_fin;
    } else {
      bloques.push({
        inicio: item.hora_inicio,
        fin: item.hora_fin,
        asignatura: item.asignatura,
        docente: item.docente,
        grupo: item.grupo,
        bloque: item.bloque,
        codigo_asignatura: item.codigo_asignatura,
      });
    }
  }

  return bloques;
}

export function HorarioSemanal({ items, periodo, mensaje }: HorarioSemanalProps) {
  if (items.length === 0) {
    return (
      <StateMessage
        icon={<CalendarIcon size={22} />}
        title="Sin horarios registrados"
        description={
          mensaje ?? 'No hay franjas registradas para este espacio en el periodo.'
        }
      />
    );
  }

  const porDia = new Map<string, Horario[]>();
  for (const item of items) {
    const diaNormalizado = normalizarDia(item.dia);
    const dia =
      DIAS.find((candidato) => normalizarDia(candidato) === diaNormalizado) ??
      item.dia;
    const existentes = porDia.get(dia) ?? [];
    existentes.push(item);
    porDia.set(dia, existentes);
  }

  const dias = [
    ...DIAS.filter((dia) => porDia.has(dia)),
    ...[...porDia.keys()].filter((dia) => !DIAS.includes(dia)),
  ];

  return (
    <div className="gv-week">
      <p className="gv-week-period">
        Periodo <strong>{periodo ?? 'sin definir'}</strong> · {items.length}{' '}
        {items.length === 1 ? 'franja' : 'franjas'}
      </p>
      {dias.map((dia) => {
        const franjas = porDia.get(dia) ?? [];
        const bloques = agruparConsecutivas(franjas);
        return (
          <section className="gv-day" key={dia}>
            <h4>
              {dia}
              <span>
                {franjas.length} {franjas.length === 1 ? 'franja' : 'franjas'}
              </span>
            </h4>
            <div className="gv-day-items">
              {bloques.map((bloque, index) => (
                <article
                  className="gv-class"
                  key={`${bloque.asignatura}-${bloque.inicio}-${index}`}
                  style={{ borderLeftColor: colorAsignatura(bloque.asignatura) }}
                >
                  <span className="gv-class-time">
                    {formatTime(bloque.inicio)} – {formatTime(bloque.fin)}
                  </span>
                  <strong>{bloque.asignatura}</strong>
                  {bloque.docente ? (
                    <span className="gv-class-meta">{bloque.docente}</span>
                  ) : null}
                  <div className="gv-class-tags">
                    {bloque.grupo ? <span className="gv-tag">Grupo {bloque.grupo}</span> : null}
                    {bloque.bloque ? <span className="gv-tag">Bloque {bloque.bloque}</span> : null}
                    {bloque.codigo_asignatura ? (
                      <span className="gv-tag">{bloque.codigo_asignatura}</span>
                    ) : null}
                  </div>
                </article>
              ))}
            </div>
          </section>
        );
      })}
    </div>
  );
}
