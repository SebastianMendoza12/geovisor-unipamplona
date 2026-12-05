import axios from 'axios';

import type {
  CapaFeatureCollection,
  CapasCatalogoResponse,
  EspaciosResponse,
  HorariosResponse,
  SaludResponse,
} from '../types';

const baseURL =
  import.meta.env.VITE_API_URL?.trim() || 'http://127.0.0.1:8000/api/v1';

export const api = axios.create({
  baseURL,
  timeout: 20000,
  headers: { Accept: 'application/json' },
});

export interface EspaciosParams {
  bloque?: string;
  edificio?: string;
  tipo?: string;
  codigo?: string;
  q?: string;
  periodo?: string;
  limite?: number;
  desplazamiento?: number;
}

export interface HorariosParams {
  espacio?: string;
  asignatura?: string;
  docente?: string;
  dia?: string;
  grupo?: string;
  periodo?: string;
  limite?: number;
  desplazamiento?: number;
}

export function getApiError(error: unknown): string {
  if (axios.isAxiosError(error)) {
    const detail = (error.response?.data as { detail?: unknown } | undefined)
      ?.detail;

    if (typeof detail === 'string') {
      return detail;
    }

    if (Array.isArray(detail)) {
      const mensajes = detail
        .map((item) => {
          if (typeof item === 'object' && item !== null && 'msg' in item) {
            return String((item as { msg: unknown }).msg);
          }
          return String(item);
        })
        .join(' ');
      if (mensajes) {
        return mensajes;
      }
    }

    if (error.code === 'ECONNABORTED') {
      return 'La API tardó demasiado en responder. Intente nuevamente.';
    }

    if (!error.response) {
      return 'No se pudo conectar con la API. Verifique que el backend esté corriendo en http://127.0.0.1:8000.';
    }

    return `La API respondió con un error ${error.response.status}.`;
  }

  return error instanceof Error ? error.message : 'Ocurrió un error inesperado.';
}

export async function fetchSalud(): Promise<SaludResponse> {
  const { data } = await api.get<SaludResponse>('/salud');
  return data;
}

export async function fetchCatalogo(): Promise<CapasCatalogoResponse> {
  const { data } = await api.get<CapasCatalogoResponse>('/geovisor/capas/catalogo');
  return data;
}

export async function fetchCapas(capas?: string[]): Promise<CapaFeatureCollection> {
  const { data } = await api.get<CapaFeatureCollection>('/geovisor/capas', {
    params: capas?.length ? { capas: capas.join(',') } : undefined,
  });
  return data;
}

export async function fetchEspacios(
  params: EspaciosParams = {},
): Promise<EspaciosResponse> {
  const { data } = await api.get<EspaciosResponse>('/espacios', { params });
  return data;
}

export async function fetchHorarios(
  params: HorariosParams = {},
): Promise<HorariosResponse> {
  const { data } = await api.get<HorariosResponse>('/horarios', { params });
  return data;
}
