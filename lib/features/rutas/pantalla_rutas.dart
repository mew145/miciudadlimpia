import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/iconos.dart';

import 'package:provider/provider.dart';

import '../../core/geo.dart';
import '../../core/tema/colores.dart';
import '../../data/consultas.dart';
import '../../estado/ajustes.dart';
import '../../estado/mapa_estado.dart';
import '../mapa/camara.dart';
import '../mapa/mapa_base.dart';
import 'lista_rutas_zona.dart';

class PantallaRutas extends StatefulWidget {
  const PantallaRutas({super.key});

  @override
  State<PantallaRutas> createState() => _PantallaRutasState();
}

class _PantallaRutasState extends State<PantallaRutas> with TickerProviderStateMixin {
  final _mapa = MapController();
  LatLng? _origenElegido;
  late final MapaEstado _estado;

  @override
  void initState() {
    super.initState();
    _estado = context.read<MapaEstado>();
  }

  @override
  void dispose() {
    // Al salir, el mapa principal vuelve a mostrar todas las rutas por igual.
    WidgetsBinding.instance.addPostFrameCallback((_) => _estado.resaltarRuta(null));
    super.dispose();
  }

  void _elegirLugar(LatLng p) {
    setState(() => _origenElegido = p);
    _estado.resaltarRuta(null);
  }

  void _resaltar(RutaCercana rc) {
    _estado.resaltarRuta(identical(_estado.rutaActiva, rc.ruta) ? null : rc.ruta);
    final linea = rc.ruta.lineas.expand((l) => l).toList();
    if (linea.isEmpty) return;
    final animar = context.read<Ajustes>().animar(context);
    final limites = LatLngBounds.fromPoints(linea);
    if (!animar) {
      _mapa.fitCamera(CameraFit.bounds(bounds: limites, padding: const EdgeInsets.all(40)));
      return;
    }
    final destino = CameraFit.bounds(bounds: limites, padding: const EdgeInsets.all(40)).fit(_mapa.camera);
    moverCamara(_mapa, this, destino.center, zoom: destino.zoom.clamp(12, 17));
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<MapaEstado>();
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final origen = _origenElegido ?? estado.referencia;
    final todas = estado.municipales?.rutas ?? const [];
    var radio = 200.0;
    var cercanas = rutasCercanas(todas, origen, radioMetros: radio);
    if (cercanas.isEmpty) {
      radio = 600;
      cercanas = rutasCercanas(todas, origen, radioMetros: radio);
    }
    final lugar = _origenElegido != null
        ? 'del lugar que marcaste'
        : estado.lugarElegido != null
        ? 'de ${estado.nombreLugar ?? 'la zona elegida'}'
        : (estado.ubicacion != null ? 'de tu ubicación' : 'del centro de la ciudad');

    final lista = ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text(
          cercanas.isEmpty
              ? 'Ninguna ruta registrada pasa cerca'
              : cercanas.length == 1
              ? '1 ruta pasa cerca'
              : '${cercanas.length} rutas pasan cerca',
          style: textos.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          'A menos de ${formatoDistancia(radio)} $lugar. Saca la basura poco antes del turno: la Alcaldía no publica horas exactas por calle. Toca el mapa para consultar otro lugar.',
          style: textos.bodyMedium?.copyWith(color: c.textoSuave),
        ),
        const SizedBox(height: 14),
        for (final rc in cercanas) ...[
          _TarjetaRuta(
            rc: rc,
            activa: identical(estado.rutaActiva, rc.ruta),
            fijada: estado.estaFijada(rc.ruta),
            alTocar: () => _resaltar(rc),
            alFijar: () => estado.alternarRutaFijada(rc.ruta),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 20),
        const ListaRutasZona(),
      ],
    );

    final mapa = Stack(
      children: [
        MapaBase(
          controlador: _mapa,
          alTocarPunto: (p) => context.push('/punto/${p.id}'),
          alTocarMapa: _elegirLugar,
          centroInicial: origen,
        ),
        if (_origenElegido != null)
          IgnorePointer(
            child: FlutterMapOverlay(controlador: _mapa, punto: _origenElegido!),
          ),
      ],
    );

    final ancho = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Recolección')),
      body: ancho
          ? Row(
              children: [
                SizedBox(width: 420, child: lista),
                Expanded(child: mapa),
              ],
            )
          : Column(
              children: [
                SizedBox(height: MediaQuery.sizeOf(context).height * 0.4, child: mapa),
                Expanded(child: lista),
              ],
            ),
    );
  }
}

/// Marca el lugar elegido tocando el mapa.
class FlutterMapOverlay extends StatelessWidget {
  const FlutterMapOverlay({super.key, required this.controlador, required this.punto});
  final MapController controlador;
  final LatLng punto;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: controlador.mapEventStream,
      builder: (context, _) {
        final pantalla = controlador.camera.latLngToScreenOffset(punto);
        return Stack(
          children: [
            Positioned(
              left: pantalla.dx - 14,
              top: pantalla.dy - 28,
              child: Icon(IconosFill.mapPin, size: 28, color: context.colores.texto),
            ),
          ],
        );
      },
    );
  }
}

class _TarjetaRuta extends StatelessWidget {
  const _TarjetaRuta({
    required this.rc,
    required this.activa,
    required this.fijada,
    required this.alTocar,
    required this.alFijar,
  });
  final RutaCercana rc;
  final bool activa;
  final VoidCallback alTocar;
  final bool fijada;
  final VoidCallback alFijar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final r = rc.ruta;
    final color = c.colorTurno(r.turno);
    return Semantics(
      selected: activa,
      button: true,
      child: Material(
        color: activa ? c.fondo : c.superficie,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: alTocar,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: activa ? color : c.linea, width: 1.5),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 6,
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: Text(r.titulo, style: textos.titleSmall)),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(IconosFill.truck, size: 14, color: color),
                                  const SizedBox(width: 4),
                                  Text(r.turno.nombre, style: textos.labelSmall?.copyWith(color: c.texto)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (r.nombre != null) ...[
                          const SizedBox(height: 4),
                          Text(r.servicioLegible, style: textos.bodySmall),
                        ],
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                [
                                  if (r.codigo != null) 'Código ${r.codigo}',
                                  'a ${formatoDistancia(rc.distancia)}',
                                ].join(', '),
                                style: textos.bodySmall,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: alFijar,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor: fijada ? c.primarioTexto : c.textoSuave,
                              ),
                              icon: Icon(fijada ? IconosFill.pushPin : IconosRegular.pushPin, size: 18),
                              label: Text(fijada ? 'En el mapa' : 'Ver en el mapa'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
