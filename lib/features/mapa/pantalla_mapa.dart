import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/geo.dart';
import '../../core/iconos.dart';

import 'package:provider/provider.dart';

import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../../data/consultas.dart';
import '../../data/modelos.dart';
import '../../estado/ajustes.dart';
import '../../estado/mapa_estado.dart';
import '../comun/componentes.dart';
import 'camara.dart';
import 'mapa_base.dart';
import 'menu_capas.dart';
import 'panel_aqui_cerca.dart';

class PantallaMapa extends StatefulWidget {
  const PantallaMapa({super.key});

  @override
  State<PantallaMapa> createState() => _PantallaMapaState();
}

class _PantallaMapaState extends State<PantallaMapa> with TickerProviderStateMixin {
  final _mapa = MapController();
  final _hoja = DraggableScrollableController();
  final _busqueda = TextEditingController();
  final _focoBusqueda = FocusNode();
  final _scrollLateral = ScrollController();

  /// Centro del mapa tras moverlo con el dedo (para "Buscar en esta zona").
  final _centroMapa = ValueNotifier<LatLng?>(null);
  PuntoReciclaje? _seleccionado;

  @override
  void initState() {
    super.initState();
    _focoBusqueda.addListener(() => setState(() {}));
    // Si ya hay permiso, ubicar sin preguntar; si no, esperar a que el usuario toque el botón.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.always || permiso == LocationPermission.whileInUse) {
        await _ubicar(silencioso: true);
      }
    });
  }

  @override
  void dispose() {
    _busqueda.dispose();
    _focoBusqueda.dispose();
    _hoja.dispose();
    _scrollLateral.dispose();
    _centroMapa.dispose();
    super.dispose();
  }

  bool get _animar => context.read<Ajustes>().animar(context);

  Future<void> _ubicar({bool silencioso = false}) async {
    final estado = context.read<MapaEstado>();
    final pos = await estado.ubicar();
    if (!mounted) return;
    if (pos != null) {
      // "Usar mi ubicación" deja de lado la zona que se había elegido.
      estado.olvidarLugar();
      _centroMapa.value = null;
      await moverCamara(_mapa, this, pos, zoom: 16, animar: _animar);
      return;
    }
    if (silencioso) return;
    final (mensaje, accion) = switch (estado.estadoUbicacion) {
      EstadoUbicacion.servicioApagado => (
        'El GPS está apagado. Actívalo para ver lo que tienes cerca.',
        SnackBarAction(label: 'Activar', onPressed: Geolocator.openLocationSettings),
      ),
      EstadoUbicacion.denegadaParaSiempre => (
        'La ubicación está bloqueada para esta app. Puedes activarla en los ajustes del teléfono.',
        SnackBarAction(label: 'Abrir ajustes', onPressed: Geolocator.openAppSettings),
      ),
      EstadoUbicacion.denegada => (
        'Sin permiso de ubicación. Mostramos los puntos cerca del centro de la ciudad.',
        null,
      ),
      _ => ('No pudimos obtener tu ubicación. Intenta de nuevo en un momento.', null),
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje), action: accion));
  }

  void _abrirPunto(PuntoReciclaje p) {
    setState(() => _seleccionado = p);
    context.push('/punto/${p.id}').then((_) {
      if (mounted) setState(() => _seleccionado = null);
    });
  }

  /// "Buscar en esta zona": lo cercano pasa al centro del mapa, con el nombre
  /// de la zona más próxima si está a menos de 1 km.
  void _buscarAqui(LatLng centro) {
    final estado = context.read<MapaEstado>();
    final zona = zonaMasCercana(estado.municipales?.zonas ?? const [], centro);
    final nombre = zona != null && distanciaMetros(zona.ubicacion, centro) < 1000 ? zona.nombre : null;
    estado.elegirLugar(centro, nombre: nombre);
    _centroMapa.value = null;
  }

  void _abrirBasurero(int indice) => context.push('/basurero/$indice');

  Future<void> _irAResultado(ResultadoBusqueda r) async {
    _busqueda.clear();
    _focoBusqueda.unfocus();
    // Al buscar una zona, "Aquí cerca" pasa a esa zona.
    if (r.tipo == TipoResultado.zona) {
      context.read<MapaEstado>().elegirLugar(r.ubicacion, nombre: r.titulo);
      _centroMapa.value = null;
    }
    await moverCamara(_mapa, this, r.ubicacion, zoom: r.tipo == TipoResultado.zona ? 16 : 17.5, animar: _animar);
    if (r.punto != null && mounted) _abrirPunto(r.punto!);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, medidas) {
        final ancho = medidas.maxWidth >= 900;
        return Scaffold(body: ancho ? _escritorio() : _telefono());
      },
    );
  }

  Widget _mapaConBotones({required double margenInferior, required double margenSuperior}) {
    return Stack(
      children: [
        Positioned.fill(
          child: MapaBase(
            controlador: _mapa,
            alTocarPunto: _abrirPunto,
            alTocarBasurero: _abrirBasurero,
            alMoverMapa: (centro) => _centroMapa.value = centro,
            puntoSeleccionado: _seleccionado,
          ),
        ),
        Positioned(
          top: margenSuperior,
          left: 0,
          right: 0,
          child: Center(
            child: ListenableBuilder(
              listenable: Listenable.merge([_centroMapa, context.read<MapaEstado>()]),
              builder: (context, _) {
                final centro = _centroMapa.value;
                if (centro == null || !context.read<MapaEstado>().lejosDeReferencia(centro)) {
                  return const SizedBox.shrink();
                }
                return _BotonBuscarAqui(alTocar: () => _buscarAqui(centro));
              },
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: margenInferior,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BotonFlotante(
                icono: IconosRegular.stack,
                etiqueta: 'Capas del mapa',
                alPresionar: () => mostrarMenuCapas(context),
              ),
              const SizedBox(height: 10),
              Consumer<MapaEstado>(
                builder: (context, estado, _) => BotonFlotante(
                  icono: estado.estadoUbicacion == EstadoUbicacion.buscando
                      ? IconosRegular.circleNotch
                      : IconosRegular.crosshairSimple,
                  etiqueta: 'Centrar en mi ubicación',
                  color: ColoresApp.ubicacion,
                  alPresionar: _ubicar,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _telefono() {
    final relleno = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        Positioned.fill(
          child: _mapaConBotones(
            margenInferior: MediaQuery.sizeOf(context).height * 0.36 + 16,
            margenSuperior: relleno.top + 142,
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          top: relleno.top + 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BarraBusqueda(controlador: _busqueda, foco: _focoBusqueda, alElegir: _irAResultado),
              if (!_focoBusqueda.hasFocus) ...[const SizedBox(height: 10), const _FilaCapas()],
            ],
          ),
        ),
        DraggableScrollableSheet(
          controller: _hoja,
          initialChildSize: 0.36,
          minChildSize: 0.14,
          maxChildSize: 0.88,
          snap: true,
          snapSizes: const [0.14, 0.36, 0.88],
          builder: (context, scroll) => _HojaInferior(
            child: PanelAquiCerca(
              scroll: scroll,
              alElegirPunto: _abrirPunto,
              alElegirBasurero: _abrirBasurero,
              alPedirUbicacion: _ubicar,
              conAsa: true,
            ),
          ),
        ),
      ],
    );
  }

  Widget _escritorio() {
    final c = context.colores;
    return Row(
      children: [
        Container(
          width: 400,
          decoration: BoxDecoration(
            color: c.superficie,
            border: Border(right: BorderSide(color: c.linea)),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: _BarraBusqueda(
                    controlador: _busqueda,
                    foco: _focoBusqueda,
                    alElegir: _irAResultado,
                    plana: true,
                  ),
                ),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: _FilaCapas(envolver: true)),
                const SizedBox(height: 8),
                Expanded(
                  child: PanelAquiCerca(
                    scroll: _scrollLateral,
                    alElegirPunto: _abrirPunto,
                    alElegirBasurero: _abrirBasurero,
                    alPedirUbicacion: _ubicar,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: _mapaConBotones(margenInferior: 24, margenSuperior: 16)),
      ],
    );
  }
}

class _HojaInferior extends StatelessWidget {
  const _HojaInferior({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Container(
      decoration: BoxDecoration(
        color: c.superficie,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [BoxShadow(color: c.sombra, blurRadius: 24, offset: const Offset(0, -6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _BarraBusqueda extends StatelessWidget {
  const _BarraBusqueda({required this.controlador, required this.foco, required this.alElegir, this.plana = false});

  final TextEditingController controlador;
  final FocusNode foco;
  final ValueChanged<ResultadoBusqueda> alElegir;
  final bool plana;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final estado = context.watch<MapaEstado>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: c.superficie,
            borderRadius: BorderRadius.circular(18),
            border: plana ? Border.all(color: c.linea, width: 1.5) : null,
            boxShadow: plana ? null : [BoxShadow(color: c.sombra, blurRadius: 20, offset: const Offset(0, 6))],
          ),
          child: Row(
            children: [
              const Padding(padding: EdgeInsets.only(left: 6, right: 4), child: LogoApp(tamano: 34)),
              Expanded(
                child: TextField(
                  controller: controlador,
                  focusNode: foco,
                  textInputAction: TextInputAction.search,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    hintText: 'Buscar zona, calle o punto',
                    hintStyle: TextStyle(color: c.textoSuave),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    prefixIcon: Icon(IconosRegular.magnifyingGlass, size: 20, color: c.textoSuave),
                    prefixIconConstraints: const BoxConstraints(minWidth: 30),
                  ),
                  onSubmitted: (texto) {
                    final r = buscar(texto, estado.municipales?.zonas ?? const [], estado.puntos);
                    if (r.isNotEmpty) alElegir(r.first);
                  },
                ),
              ),
              ListenableBuilder(
                listenable: controlador,
                builder: (context, _) => controlador.text.isEmpty
                    ? const SizedBox(width: 8)
                    : IconButton(
                        onPressed: controlador.clear,
                        tooltip: 'Borrar búsqueda',
                        icon: Icon(IconosRegular.x, color: c.textoSuave),
                      ),
              ),
            ],
          ),
        ),
        ListenableBuilder(
          listenable: controlador,
          builder: (context, _) {
            if (!foco.hasFocus || controlador.text.trim().length < 2) return const SizedBox.shrink();
            final resultados = buscar(controlador.text, estado.municipales?.zonas ?? const [], estado.puntos);
            return Container(
              margin: const EdgeInsets.only(top: 8),
              constraints: const BoxConstraints(maxHeight: 360),
              decoration: BoxDecoration(
                color: c.superficie,
                borderRadius: BorderRadius.circular(16),
                border: plana ? Border.all(color: c.linea) : null,
                boxShadow: plana ? null : [BoxShadow(color: c.sombra, blurRadius: 20, offset: const Offset(0, 6))],
              ),
              child: resultados.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No encontramos "${controlador.text.trim()}". Prueba con el nombre de la zona, por ejemplo Sopocachi o Villa Fátima.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: c.textoSuave),
                      ),
                    )
                  : ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      children: [
                        for (final r in resultados)
                          ListTile(
                            leading: Icon(
                              r.tipo == TipoResultado.zona ? IconosRegular.mapPin : IconosFill.recycle,
                              color: r.tipo == TipoResultado.zona ? c.textoSuave : c.primarioTexto,
                            ),
                            title: Text(r.titulo, style: Theme.of(context).textTheme.titleSmall),
                            subtitle: Text(r.subtitulo, style: Theme.of(context).textTheme.bodySmall),
                            onTap: () => alElegir(r),
                          ),
                      ],
                    ),
            );
          },
        ),
      ],
    );
  }
}

class _FilaCapas extends StatelessWidget {
  const _FilaCapas({this.envolver = false});
  final bool envolver;

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<MapaEstado>();
    final c = context.colores;
    final chips = [
      _ChipCapa(
        icono: Icon(IconosFill.trash, size: 18, color: c.pizarra),
        texto: 'Basureros',
        activo: estado.capaBasureros,
        alTocar: estado.alternarBasureros,
        plano: envolver,
      ),
      _ChipCapa(
        icono: Icon(IconosFill.truck, size: 18, color: c.turnoTarde),
        texto: 'Rutas cerca',
        activo: estado.capaRutasCerca,
        alTocar: estado.alternarRutasCerca,
        plano: envolver,
      ),
      _ChipCapa(
        icono: Icon(IconosFill.recycle, size: 18, color: c.primarioTexto),
        texto: 'Reciclaje',
        activo: estado.capaReciclaje,
        alTocar: estado.alternarReciclaje,
        plano: envolver,
      ),
      // Material elegido desde la pestaña Reciclaje: se quita aquí.
      if (estado.filtro != FiltroResiduo.todo)
        _ChipCapa(
          icono: IconoResiduo(estado.filtro.representante!, tamano: 22),
          texto: estado.filtro.nombre,
          etiqueta: 'Quitar filtro de ${estado.filtro.nombre.toLowerCase()}',
          activo: true,
          alTocar: () => estado.elegirFiltro(FiltroResiduo.todo),
          plano: envolver,
        ),
    ];
    if (envolver) return Wrap(spacing: 6, runSpacing: 6, children: chips);
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => chips[i],
      ),
    );
  }
}

/// Chip para encender o apagar una capa del mapa.
class _ChipCapa extends StatelessWidget {
  const _ChipCapa({
    required this.icono,
    required this.texto,
    required this.activo,
    required this.alTocar,
    this.etiqueta,
    this.plano = false,
  });
  final Widget icono;
  final String texto;
  final String? etiqueta;
  final bool activo;
  final VoidCallback alTocar;
  final bool plano;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Semantics(
      toggled: etiqueta == null ? activo : null,
      button: true,
      label: etiqueta,
      excludeSemantics: etiqueta != null,
      child: Material(
        color: activo ? c.tinte : c.superficie,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: alTocar,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 48,
            padding: const EdgeInsets.only(left: 10, right: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: activo ? c.texto : c.linea, width: activo ? 1.5 : 1),
              boxShadow: plano
                  ? null
                  : [BoxShadow(color: c.sombra.withValues(alpha: 0.12), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(opacity: activo ? 1 : 0.5, child: icono),
                const SizedBox(width: 8),
                Text(
                  texto,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: activo ? c.texto : c.textoSuave,
                    decoration: activo ? null : TextDecoration.lineThrough,
                    decorationColor: c.textoSuave,
                  ),
                ),
                // Chip que se quita al tocarlo (filtro de material).
                if (etiqueta != null) ...[const SizedBox(width: 6), Icon(IconosRegular.x, size: 16, color: c.texto)],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aparece al mover el mapa lejos de lo que muestra "Aquí cerca".
class _BotonBuscarAqui extends StatelessWidget {
  const _BotonBuscarAqui({required this.alTocar});
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Material(
      color: c.texto,
      borderRadius: BorderRadius.circular(99),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: alTocar,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(IconosRegular.magnifyingGlass, size: 18, color: c.fondo),
              const SizedBox(width: 8),
              Text(
                'Buscar en esta zona',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.fondo),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Marca de la app: tres contenedores de colores dentro de un cuadro verde.
class LogoApp extends StatelessWidget {
  const LogoApp({super.key, this.tamano = 34});
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final barra = tamano * 0.15;
    return Semantics(
      label: 'Mi Ciudad Limpia',
      child: Container(
        width: tamano,
        height: tamano,
        padding: EdgeInsets.only(bottom: tamano * 0.22),
        decoration: BoxDecoration(color: c.primario, borderRadius: BorderRadius.circular(tamano * 0.3)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (alto, color) in [
              (0.36, const Color(0xFFF3D27A)),
              (0.48, Colors.white),
              (0.30, const Color(0xFF9BDDBA)),
            ]) ...[
              Container(
                width: barra,
                height: tamano * alto,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
              ),
              SizedBox(width: tamano * 0.06),
            ],
          ],
        ),
      ),
    );
  }
}

/// Usado por otras pantallas para centrar el mapa en un punto concreto.
LatLng puntoMedio(List<LatLng> puntos) {
  final lat = puntos.map((p) => p.latitude).reduce((a, b) => a + b) / puntos.length;
  final lng = puntos.map((p) => p.longitude).reduce((a, b) => a + b) / puntos.length;
  return LatLng(lat, lng);
}
