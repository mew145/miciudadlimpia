import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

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
import 'panel_cercanos.dart';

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
  final _scaffold = GlobalKey<ScaffoldState>();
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
    super.dispose();
  }

  bool get _animar => context.read<Ajustes>().animar(context);

  Future<void> _ubicar({bool silencioso = false}) async {
    final estado = context.read<MapaEstado>();
    final pos = await estado.ubicar();
    if (!mounted) return;
    if (pos != null) {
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

  Future<void> _irAResultado(ResultadoBusqueda r) async {
    _busqueda.clear();
    _focoBusqueda.unfocus();
    await moverCamara(_mapa, this, r.ubicacion, zoom: r.tipo == TipoResultado.zona ? 16 : 17.5, animar: _animar);
    if (r.punto != null && mounted) _abrirPunto(r.punto!);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, medidas) {
        final ancho = medidas.maxWidth >= 900;
        return Scaffold(key: _scaffold, drawer: const _MenuLateral(), body: ancho ? _escritorio() : _telefono());
      },
    );
  }

  Widget _mapaConBotones({required double margenInferior}) {
    return Stack(
      children: [
        Positioned.fill(
          child: MapaBase(controlador: _mapa, alTocarPunto: _abrirPunto, puntoSeleccionado: _seleccionado),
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
        Positioned.fill(child: _mapaConBotones(margenInferior: MediaQuery.sizeOf(context).height * 0.36 + 16)),
        Positioned(
          left: 16,
          right: 16,
          top: relleno.top + 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BarraBusqueda(
                controlador: _busqueda,
                foco: _focoBusqueda,
                alAbrirMenu: () => _scaffold.currentState?.openDrawer(),
                alElegir: _irAResultado,
              ),
              if (!_focoBusqueda.hasFocus) ...[const SizedBox(height: 10), const _FilaFiltros()],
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
            child: PanelCercanos(scroll: scroll, alElegir: _abrirPunto, conAsa: true),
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
                    alAbrirMenu: () => _scaffold.currentState?.openDrawer(),
                    alElegir: _irAResultado,
                    plana: true,
                  ),
                ),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: _FilaFiltros(envolver: true)),
                const SizedBox(height: 8),
                Expanded(
                  child: PanelCercanos(scroll: ScrollController(), alElegir: _abrirPunto),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: _mapaConBotones(margenInferior: 24)),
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
  const _BarraBusqueda({
    required this.controlador,
    required this.foco,
    required this.alAbrirMenu,
    required this.alElegir,
    this.plana = false,
  });

  final TextEditingController controlador;
  final FocusNode foco;
  final VoidCallback alAbrirMenu;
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
              IconButton(
                onPressed: alAbrirMenu,
                tooltip: 'Abrir menú',
                icon: Icon(IconosRegular.list, color: c.texto),
              ),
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

class _FilaFiltros extends StatelessWidget {
  const _FilaFiltros({this.envolver = false});
  final bool envolver;

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<MapaEstado>();
    final chips = [
      for (final f in FiltroResiduo.values)
        _ChipFiltro(filtro: f, activo: estado.filtro == f, alElegir: () => estado.elegirFiltro(f), plano: envolver),
    ];
    if (envolver) return Wrap(spacing: 6, runSpacing: 6, children: chips);
    return SizedBox(
      height: 42,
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

class _ChipFiltro extends StatelessWidget {
  const _ChipFiltro({required this.filtro, required this.activo, required this.alElegir, this.plano = false});
  final FiltroResiduo filtro;
  final bool activo;
  final VoidCallback alElegir;
  final bool plano;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final rep = filtro.representante;
    return Semantics(
      selected: activo,
      button: true,
      child: Material(
        color: activo ? c.texto : c.superficie,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: alElegir,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: plano ? 38 : 42,
            padding: EdgeInsets.only(left: rep == null ? 14 : 7, right: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: activo ? c.texto : c.linea),
              boxShadow: plano
                  ? null
                  : [BoxShadow(color: c.sombra.withValues(alpha: 0.12), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (rep != null) ...[IconoResiduo(rep, tamano: 24), const SizedBox(width: 8)],
                Text(
                  filtro.nombre,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: activo ? c.fondo : c.texto),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuLateral extends StatelessWidget {
  const _MenuLateral();

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    Widget opcion(IconData icono, String texto, String ruta) => ListTile(
      leading: Icon(icono, color: c.texto),
      title: Text(texto, style: Theme.of(context).textTheme.titleSmall),
      minTileHeight: 52,
      onTap: () {
        Navigator.of(context).pop();
        context.push(ruta);
      },
    );
    return Drawer(
      backgroundColor: c.superficie,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  const LogoApp(tamano: 36),
                  const SizedBox(width: 12),
                  Text('Mi Ciudad Limpia', style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            ),
            opcion(IconosRegular.truck, 'Rutas del carro', '/rutas'),
            opcion(IconosRegular.bookOpenText, 'Qué reciclar', '/guia'),
            opcion(IconosRegular.mapPinPlus, 'Registrar un punto', '/punto-nuevo'),
            opcion(IconosRegular.userCircle, 'Mi cuenta', '/cuenta'),
            opcion(IconosRegular.gearSix, 'Ajustes', '/ajustes'),
            const Divider(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Datos de contenedores, rutas y puntos verdes: Gobierno Autónomo Municipal de La Paz, SIT.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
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
