import type { ReactNode } from 'react';

import { InfoIcon, WarningIcon } from './Icons';

interface StateMessageProps {
  title: string;
  description?: string;
  tone?: 'info' | 'empty' | 'error';
  icon?: ReactNode;
  action?: ReactNode;
}

export function StateMessage({
  title,
  description,
  tone = 'empty',
  icon,
  action,
}: StateMessageProps) {
  const defaultIcon =
    tone === 'error' ? <WarningIcon size={22} /> : <InfoIcon size={22} />;

  return (
    <div className={`gv-state gv-state--${tone}`} role={tone === 'error' ? 'alert' : 'status'}>
      <span className="gv-state-icon">{icon ?? defaultIcon}</span>
      <strong>{title}</strong>
      {description ? <p>{description}</p> : null}
      {action ? <div className="gv-state-action">{action}</div> : null}
    </div>
  );
}

export function LoadingRows({ rows = 4 }: { rows?: number }) {
  return (
    <div className="gv-skeleton" aria-hidden="true">
      {Array.from({ length: rows }, (_, index) => (
        <div className="gv-skeleton-row" key={index}>
          <span className="gv-skeleton-line gv-skeleton-line--short" />
          <span className="gv-skeleton-line" />
        </div>
      ))}
    </div>
  );
}

export function Spinner({ label = 'Cargando…' }: { label?: string }) {
  return (
    <span className="gv-spinner" role="status">
      <span className="gv-spinner-ring" aria-hidden="true" />
      <span>{label}</span>
    </span>
  );
}
