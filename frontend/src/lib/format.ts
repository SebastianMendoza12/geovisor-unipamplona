export function formatTime(value: string): string {
  return value.slice(0, 5);
}

export function formatNumber(
  value: number | null | undefined,
  maximumFractionDigits = 0,
): string {
  if (value === null || value === undefined || Number.isNaN(value)) {
    return '—';
  }
  return new Intl.NumberFormat('es-CO', {
    maximumFractionDigits,
  }).format(value);
}

export function formatArea(value: number | null | undefined): string {
  if (value === null || value === undefined) {
    return '—';
  }
  return `${formatNumber(value, 2)} m²`;
}

export function formatPeriodo(value: string | null | undefined): string {
  return value?.trim() || 'Sin periodo';
}
