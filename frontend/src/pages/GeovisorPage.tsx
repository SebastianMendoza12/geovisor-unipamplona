import { useCallback, useEffect, useMemo, useRef, useState } from 'react';

import {
  fetchCapas,
  fetchCatalogo,
  fetchEspacios,
  fetchHorarios,
  fetchSalud,
  getApiError,
} from '../api/client';
import { CapasPanel } from '../components/CapasPanel';
import { DetailPanel } from '../components/DetailPanel';
import { EspaciosPanel } from '../components/EspaciosPanel';
import { Header } from '../components/Header';
import { HorariosPanel } from '../components/HorariosPanel';
import { MapLegend } from '../components/MapLegend';
import { MapView } from '../components/MapView';
import { Sidebar } from '../components/Sidebar';
import { StateMessage } from '../components/StateMessage';
import { featureCenter, geometryCenter, pointToLatLng } from '../lib/geo';
import type {
  ApiStatus,
  CapaFeature,
  CapaInfo,
  Espacio,
  Horario,
  HorarioFiltros,
  HorariosResponse,
  MapFocus,
  MobilePanel,
  SaludResponse,
  Selection,
  SidebarTab,
} from '../types';

const LIMITE_ESPACIOS = 100;

export function GeovisorPage() {
  const [apiStatus, setApiStatus] = useState<ApiStatus>('checking');
  const [salud, setSalud] = useState<SaludResponse | null>(null);

  const [catalogo, setCatalogo] = useState<CapaInfo[]>([]);
  const [totalRegistros, setTotalRegistros] = useState(0);
  const [features, setFeatures] = useState<CapaFeature[]>([]);
  const [capasLoading, setCapasLoading] = useState(true);
  const [capasError, setCapasError] = useState<string | null>(null);
  const [activeLayers, setActiveLayers] = useState<Set<string>>(new Set());
  const layersInitialized = useRef(false);

  const [query, setQuery] = useState('');
  const [espacios, setEspacios] = useState<Espacio[]>([]);
  const [totalEspacios, setTotalEspacios] = useState(0);
  const [espaciosLoading, setEspaciosLoading] = useState(true);
  const [espaciosError, setEspaciosError] = useState<string | null>(null);

  const [tab, setTab] = useState<SidebarTab>('espacios');
  const [mobilePanel, setMobilePanel] = useState<MobilePanel>(null);

  const [selection, setSelection] = useState<Selection | null>(null);
  const [focus, setFocus] = useState<MapFocus | null>(null);
  const [detalleHorarios, setDetalleHorarios] = useState<HorariosResponse | null>(
    null,
  );
  const [detalleLoading, setDetalleLoading] = useState(false);
  const [detalleError, setDetalleError] = useState<string | null>(null);
  const detalleRequest = useRef(0);

  const [horarioFiltros, setHorarioFiltros] = useState<HorarioFiltros>({
    asignatura: '',
    docente: '',
    dia: '',
  });
  const [busquedaHorarios, setBusquedaHorarios] =
    useState<HorariosResponse | null>(null);
  const [busquedaLoading, setBusquedaLoading] = useState(false);
  const [busquedaError, setBusquedaError] = useState<string | null>(null);

  const [periodos, setPeriodos] = useState<string[]>([]);
  const [periodo, setPeriodo] = useState<string | null>(null);

  const [reloadKey, setReloadKey] = useState(0);
  const [refreshing, setRefreshing] = useState(false);

  const centrarEn = useCallback((centro: [number, number], zoom = 19) => {
    const esMovil = window.matchMedia('(max-width: 860px)').matches;
    setFocus({
      lat: centro[0],
      lng: centro[1],
      zoom,
      key: Date.now(),
      // El panel de detalle ocupa la derecha (escritorio) o la parte
      // inferior (móvil); desplazamos el centro para no tapar el punto.
      offsetX: esMovil ? 0 : 190,
      offsetY: esMovil ? 180 : 0,
    });
  }, []);

  const cargarHorarioEspacio = useCallback(
    async (espacio: Espacio, periodoSeleccionado: string | null) => {
      const solicitud = detalleRequest.current + 1;
      detalleRequest.current = solicitud;
      setDetalleLoading(true);
      setDetalleError(null);

      try {
        const data = await fetchHorarios({
          espacio: espacio.nomenclatura,
          periodo: periodoSeleccionado ?? undefined,
          limite: 500,
        });
        if (solicitud !== detalleRequest.current) {
          return;
        }
        setDetalleHorarios(data);
      } catch (error) {
        if (solicitud !== detalleRequest.current) {
          return;
        }
        setDetalleHorarios(null);
        setDetalleError(getApiError(error));
      } finally {
        if (solicitud === detalleRequest.current) {
          setDetalleLoading(false);
        }
      }
    },
    [],
  );

  const limpiarDetalle = useCallback(() => {
    detalleRequest.current += 1;
    setDetalleHorarios(null);
    setDetalleError(null);
    setDetalleLoading(false);
  }, []);

  const selectEspacio = useCallback(
    (espacio: Espacio) => {
      setSelection({ kind: 'espacio', espacio });
      setMobilePanel(null);
      const centro =
        pointToLatLng(espacio.centro) ?? geometryCenter(espacio.geometria);
      if (centro) {
        centrarEn(centro);
      }
      void cargarHorarioEspacio(espacio, periodo);
    },
    [cargarHorarioEspacio, centrarEn, periodo],
  );

  const resolverEspacio = useCallback(
    async (codigo: string): Promise<Espacio | null> => {
      const objetivo = codigo.trim().toUpperCase();
      const encontrado = espacios.find(
        (espacio) => espacio.nomenclatura.trim().toUpperCase() === objetivo,
      );
      if (encontrado) {
        return encontrado;
      }

      try {
        const data = await fetchEspacios({ codigo, limite: 10 });
        return (
          data.items.find(
            (espacio) => espacio.nomenclatura.trim().toUpperCase() === objetivo,
          ) ??
          data.items[0] ??
          null
        );
      } catch {
        return null;
      }
    },
    [espacios],
  );

  const handleFeatureClick = useCallback(
    async (feature: CapaFeature) => {
      const capa = String(feature.properties.capa ?? '');

      if (capa === 'salones') {
        const codigo = String(
          feature.properties.nomenclatu ?? feature.properties.nombre ?? '',
        );
        if (codigo) {
          const espacio = await resolverEspacio(codigo);
          if (espacio) {
            selectEspacio(espacio);
            return;
          }
        }
      }

      limpiarDetalle();
      setSelection({ kind: 'feature', feature });
      setMobilePanel(null);
      const centro = featureCenter(feature);
      if (centro) {
        centrarEn(centro, 18);
      }
    },
    [centrarEn, limpiarDetalle, resolverEspacio, selectEspacio],
  );

  const handleSelectEspacio = useCallback(
    (espacio: Espacio) => {
      selectEspacio(espacio);
    },
    [selectEspacio],
  );

  const handleSelectHorario = useCallback(
    async (horario: Horario) => {
      const espacio = await resolverEspacio(horario.espacio);
      if (espacio) {
        selectEspacio(espacio);
        return;
      }

      const parcial: Espacio = {
        id: horario.cartografia_espacio_id ?? 0,
        nomenclatura: horario.espacio,
        edificio: horario.edificio,
        tipo_recurso: horario.tipo_recurso,
        capacidad: horario.capacidad,
        periodo: horario.periodo,
        cartografia_espacio_id: horario.cartografia_espacio_id,
        bloque: horario.bloque,
        edificio_cartografia: horario.edificio,
        piso: horario.piso,
        tipo_cartografia: null,
        area_m2: null,
        total_horarios: 0,
        geometria: horario.geometria,
        centro: horario.centro,
      };
      selectEspacio(parcial);
    },
    [resolverEspacio, selectEspacio],
  );

  const buscarHorarios = useCallback(async () => {
    const asignatura = horarioFiltros.asignatura.trim();
    const docente = horarioFiltros.docente.trim();
    const dia = horarioFiltros.dia;

    if (!asignatura && !docente && !dia) {
      setBusquedaError(
        'Ingrese una asignatura, un docente o seleccione un día para buscar.',
      );
      return;
    }

    setBusquedaLoading(true);
    setBusquedaError(null);
    try {
      const data = await fetchHorarios({
        asignatura: asignatura || undefined,
        docente: docente || undefined,
        dia: dia || undefined,
        limite: 400,
      });
      setBusquedaHorarios(data);
    } catch (error) {
      setBusquedaHorarios(null);
      setBusquedaError(getApiError(error));
    } finally {
      setBusquedaLoading(false);
    }
  }, [horarioFiltros]);

  const limpiarBusquedaHorarios = useCallback(() => {
    setHorarioFiltros({ asignatura: '', docente: '', dia: '' });
    setBusquedaHorarios(null);
    setBusquedaError(null);
  }, []);

  const handlePeriodoChange = useCallback(
    (nuevoPeriodo: string) => {
      setPeriodo(nuevoPeriodo);
      setBusquedaHorarios(null);
      if (selection?.kind === 'espacio') {
        void cargarHorarioEspacio(selection.espacio, nuevoPeriodo);
      }
    },
    [cargarHorarioEspacio, selection],
  );

  const toggleLayer = useCallback((capaId: string) => {
    setActiveLayers((previos) => {
      const siguientes = new Set(previos);
      if (siguientes.has(capaId)) {
        siguientes.delete(capaId);
      } else {
        siguientes.add(capaId);
      }
      return siguientes;
    });
  }, []);

  const setAllLayers = useCallback(
    (activas: boolean) => {
      setActiveLayers(
        activas ? new Set(catalogo.map((capa) => capa.id)) : new Set<string>(),
      );
    },
    [catalogo],
  );

  const handleRefresh = useCallback(() => {
    setRefreshing(true);
    setReloadKey((valor) => valor + 1);
    if (selection?.kind === 'espacio') {
      void cargarHorarioEspacio(selection.espacio, periodo);
    }
  }, [cargarHorarioEspacio, periodo, selection]);

  const handleOpenSidebar = useCallback((nuevaTab: SidebarTab) => {
    setTab(nuevaTab);
    setMobilePanel('sidebar');
  }, []);

  useEffect(() => {
    let cancelled = false;

    async function cargarBase() {
      setCapasLoading(true);

      const [saludRes, catalogoRes, capasRes, periodosRes] =
        await Promise.allSettled([
          fetchSalud(),
          fetchCatalogo(),
          fetchCapas(),
          fetchHorarios({ limite: 1 }),
        ]);

      if (cancelled) {
        return;
      }

      if (saludRes.status === 'fulfilled') {
        setSalud(saludRes.value);
        setApiStatus('online');
      } else {
        setSalud(null);
        setApiStatus('offline');
      }

      if (catalogoRes.status === 'fulfilled') {
        setCatalogo(catalogoRes.value.capas);
        setTotalRegistros(catalogoRes.value.total_registros);
      } else {
        setCatalogo([]);
        setTotalRegistros(0);
      }

      if (capasRes.status === 'fulfilled') {
        setFeatures(capasRes.value.features);
        setCapasError(null);
      } else {
        setFeatures([]);
        setCapasError(getApiError(capasRes.reason));
      }

      if (periodosRes.status === 'fulfilled') {
        setPeriodos(periodosRes.value.periodos_disponibles);
        setPeriodo((previo) => previo ?? periodosRes.value.periodo);
      }

      if (catalogoRes.status === 'fulfilled') {
        const ids = catalogoRes.value.capas.map((capa) => capa.id);
        if (!layersInitialized.current) {
          setActiveLayers(new Set(ids));
          layersInitialized.current = true;
        } else {
          setActiveLayers(
            (previas) => new Set([...previas].filter((id) => ids.includes(id))),
          );
        }
      }

      setCapasLoading(false);
      setRefreshing(false);
    }

    void cargarBase();

    return () => {
      cancelled = true;
    };
  }, [reloadKey]);

  useEffect(() => {
    let cancelled = false;
    const texto = query.trim();

    const timer = window.setTimeout(
      () => {
        setEspaciosLoading(true);

        fetchEspacios({
          q: texto || undefined,
          limite: LIMITE_ESPACIOS,
        })
          .then((data) => {
            if (cancelled) {
              return;
            }
            setEspacios(data.items);
            setTotalEspacios(data.total);
            setEspaciosError(null);
          })
          .catch((error: unknown) => {
            if (cancelled) {
              return;
            }
            setEspacios([]);
            setTotalEspacios(0);
            setEspaciosError(getApiError(error));
          })
          .finally(() => {
            if (!cancelled) {
              setEspaciosLoading(false);
            }
          });
      },
      texto ? 300 : 0,
    );

    return () => {
      cancelled = true;
      window.clearTimeout(timer);
    };
  }, [query, reloadKey]);

  const selectedId = useMemo(
    () => (selection?.kind === 'espacio' ? selection.espacio.id : null),
    [selection],
  );

  const selectedNomenclatura = useMemo(
    () => (selection?.kind === 'espacio' ? selection.espacio.nomenclatura : null),
    [selection],
  );

  return (
    <div className="gv-app">
      <Header
        apiStatus={apiStatus}
        periodo={periodo}
        periodos={periodos}
        onPeriodoChange={handlePeriodoChange}
        onOpenSidebar={handleOpenSidebar}
        onRefresh={handleRefresh}
        refreshing={refreshing}
      />

      <main className="gv-main">
        <button
          type="button"
          className={`gv-backdrop ${mobilePanel === 'sidebar' ? 'is-open' : ''}`}
          aria-label="Cerrar panel"
          onClick={() => setMobilePanel(null)}
        />
        <div
          className={`gv-sidebar-shell ${mobilePanel === 'sidebar' ? 'is-open' : ''}`}
        >
          <Sidebar
            tab={tab}
            onTabChange={setTab}
            onClose={() => setMobilePanel(null)}
            salud={salud}
          >
            {tab === 'espacios' ? (
              <EspaciosPanel
                query={query}
                onQueryChange={setQuery}
                results={espacios}
                total={totalEspacios}
                loading={espaciosLoading}
                error={espaciosError}
                selectedId={selectedId}
                onSelect={handleSelectEspacio}
              />
            ) : null}

            {tab === 'horarios' ? (
              <HorariosPanel
                filtros={horarioFiltros}
                onChange={(patch) =>
                  setHorarioFiltros((previos) => ({ ...previos, ...patch }))
                }
                onSubmit={buscarHorarios}
                onClear={limpiarBusquedaHorarios}
                results={busquedaHorarios}
                loading={busquedaLoading}
                error={busquedaError}
                selectedNomenclatura={selectedNomenclatura}
                onSelectHorario={handleSelectHorario}
              />
            ) : null}

            {tab === 'capas' ? (
              <CapasPanel
                catalogo={catalogo}
                activeLayers={activeLayers}
                loading={capasLoading}
                totalRegistros={totalRegistros}
                onToggle={toggleLayer}
                onSetAll={setAllLayers}
              />
            ) : null}
          </Sidebar>
        </div>

        <div className="gv-map-wrap">
          <MapView
            features={features}
            activeLayers={activeLayers}
            selection={selection}
            focus={focus}
            onFeatureClick={handleFeatureClick}
          />

          <MapLegend catalogo={catalogo} activeLayers={activeLayers} />

          {capasError ? (
            <div className="gv-map-error">
              <StateMessage
                tone="error"
                title="No se pudieron cargar las capas"
                description={capasError}
                action={
                  <button
                    type="button"
                    className="gv-button gv-button--primary gv-button--small"
                    onClick={handleRefresh}
                  >
                    Reintentar
                  </button>
                }
              />
            </div>
          ) : null}

          {selection ? (
            <DetailPanel
              selection={selection}
              horarios={detalleHorarios}
              loading={detalleLoading}
              error={detalleError}
              onClose={() => {
                limpiarDetalle();
                setSelection(null);
              }}
              onFocus={() => {
                if (selection.kind === 'espacio') {
                  const centro =
                    pointToLatLng(selection.espacio.centro) ??
                    geometryCenter(selection.espacio.geometria);
                  if (centro) {
                    centrarEn(centro);
                  }
                } else {
                  const centro = featureCenter(selection.feature);
                  if (centro) {
                    centrarEn(centro, 18);
                  }
                }
              }}
            />
          ) : null}
        </div>
      </main>
    </div>
  );
}
