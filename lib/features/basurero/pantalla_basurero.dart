import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/geo.dart';
import '../../core/iconos.dart';
import '../../core/tema/colores.dart';
import '../../data/consultas.dart';
import '../../data/modelos.dart';
import '../../estado/mapa_estado.dart';
import '../comun/componentes.dart';
import '../mapa/mapa_base.dart';

/// Detalle de un basurero de basura común: dónde está, cuánto recibe, cómo
/// llegar, reportarlo y qué carro pasa cerca.
class PantallaBasurero extends StatefulWidget {
  const PantallaBasurero({super.key, required this.idBasurero, this.conMapa = true});

  /// Posición del contenedor en los datos municipales.
  final String idBasurero;

  /// Las pruebas lo apagan: el mapa descarga baldosas de internet.
  final bool conMapa;

  @override
  State<PantallaBasurero> createState() => _PantallaBasureroState();
}

class _PantallaBasureroState extends State<PantallaBasurero> {
  final _mapa = MapController();

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<MapaEstado>();
    final c = context.colores;
    final indice = int.tryParse(widget.idBasurero);
    final basurero = indice == null ? null : estado.contenedor(indice);

    if (basurero == null) {
      final cargando = estado.municipales == null && estado.errorDatos == null && indice != null;
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => volverOIrAlMapa(context),
            tooltip: 'Volver',
            icon: const Icon(IconosRegular.caretLeft),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            cargando ? 'Cargando…' : 'Este basurero no existe.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      );
    }

    final contenido = _Contenido(indice: indice!, basurero: basurero);
    if (!widget.conMapa) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => volverOIrAlMapa(context),
            tooltip: 'Volver',
            icon: const Icon(IconosRegular.caretLeft),
          ),
        ),
        body: contenido,
      );
    }

    final mapa = IgnorePointer(
      child: MapaBase(
        controlador: _mapa,
        alTocarPunto: (_) {},
        centroInicial: basurero.ubicacion,
        zoomInicial: 17,
        basureroResaltado: basurero.ubicacion,
      ),
    );

    if (MediaQuery.sizeOf(context).width >= 900) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 440,
              child: Material(
                color: c.superficie,
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: IconButton(
                          onPressed: () => volverOIrAlMapa(context),
                          tooltip: 'Volver al mapa',
                          icon: const Icon(IconosRegular.caretLeft),
                        ),
                      ),
                      Expanded(child: contenido),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(child: mapa),
          ],
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          Positioned(left: 0, right: 0, top: 0, height: MediaQuery.sizeOf(context).height * 0.42, child: mapa),
          DraggableScrollableSheet(
            initialChildSize: 0.66,
            minChildSize: 0.66,
            maxChildSize: 0.94,
            builder: (context, scroll) => Container(
              decoration: BoxDecoration(
                color: c.superficie,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                boxShadow: [BoxShadow(color: c.sombra, blurRadius: 24, offset: const Offset(0, -6))],
              ),
              clipBehavior: Clip.antiAlias,
              child: _Contenido(indice: indice, basurero: basurero, scroll: scroll, conAsa: true),
            ),
          ),
          Positioned(
            left: 16,
            top: MediaQuery.paddingOf(context).top + 12,
            child: BotonFlotante(
              icono: IconosRegular.caretLeft,
              etiqueta: 'Volver al mapa',
              alPresionar: () => volverOIrAlMapa(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.indice, required this.basurero, this.scroll, this.conAsa = false});
  final int indice;
  final Contenedor basurero;
  final ScrollController? scroll;
  final bool conAsa;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final estado = context.watch<MapaEstado>();
    final metros = distanciaMetros(estado.origenUsuario, basurero.ubicacion);
    final distancia = formatoDistancia(metros);
    final rutas = rutasCercanas(
      estado.municipales?.rutas ?? const [],
      basurero.ubicacion,
      radioMetros: MapaEstado.radioRutasCerca,
    );
    final lugar = [
      if (basurero.zona != null && basurero.zona!.isNotEmpty) 'Zona ${basurero.zona}',
      if (basurero.macrodistrito != null && basurero.macrodistrito!.isNotEmpty)
        'macrodistrito ${basurero.macrodistrito}',
    ].join(', ');

    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        if (conAsa)
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 12),
              width: 40,
              height: 5,
              decoration: BoxDecoration(color: c.linea, borderRadius: BorderRadius.circular(99)),
            ),
          ),
        Row(
          children: [
            Icon(IconosFill.trash, size: 18, color: c.pizarra),
            const SizedBox(width: 6),
            Text('Contenedor municipal', style: textos.labelMedium?.copyWith(color: c.textoSuave)),
          ],
        ),
        const SizedBox(height: 6),
        Text('Basurero de basura común', style: textos.headlineMedium),
        const SizedBox(height: 6),
        Text(
          [
            if (lugar.isNotEmpty) '$lugar.',
            estado.ubicacion == null
                ? 'A $distancia del centro.'
                : 'A $distancia de ti, unos ${(metros / 75).ceil()} minutos a pie.',
          ].join(' '),
          style: textos.bodyLarge?.copyWith(color: c.textoSuave),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: c.fondo, borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (basurero.capacidad != null) ...[
                Text('Capacidad ${basurero.capacidad}', style: textos.titleSmall),
                const SizedBox(height: 4),
              ],
              Text(
                'No es para reciclar. Para plástico, papel o vidrio busca una isla verde o un contenedor diferenciado.',
                style: textos.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => abrirComoLlegar(context, basurero.ubicacion),
          icon: Transform.flip(flipX: true, child: const Icon(IconosFill.navigationArrow, size: 20)),
          label: const Text('Cómo llegar'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => context.push('/reportar?basurero=$indice'),
          icon: const Icon(IconosRegular.flag, size: 20),
          label: const Text('Reportar lleno o dañado'),
        ),
        const SizedBox(height: 26),
        Text('El carro pasa por aquí', style: textos.titleMedium),
        const SizedBox(height: 4),
        Text('La Alcaldía no publica horas exactas: saca la basura poco antes del turno.', style: textos.bodySmall),
        const SizedBox(height: 8),
        if (rutas.isEmpty)
          Text(
            'Ningún recorrido registrado pasa a menos de ${formatoDistancia(MapaEstado.radioRutasCerca)} de este basurero.',
            style: textos.bodyMedium?.copyWith(color: c.textoSuave),
          )
        else
          for (final rc in rutas) FilaRuta(ruta: rc.ruta),
        const SizedBox(height: 22),
        const Divider(),
        const SizedBox(height: 12),
        Text('Información: Gobierno Autónomo Municipal de La Paz, SIT.', style: textos.bodySmall),
      ],
    );
  }
}

/// Fila compacta de una ruta: color del turno, nombre, turno y servicio.
class FilaRuta extends StatelessWidget {
  const FilaRuta({super.key, required this.ruta, this.alTocar});
  final Ruta ruta;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: alTocar,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 36,
                decoration: BoxDecoration(color: c.colorTurno(ruta.turno), borderRadius: BorderRadius.circular(3)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ruta.titulo, style: textos.titleSmall),
                    Text(
                      'Turno ${ruta.turno.nombre.toLowerCase()}, ${ruta.tipoServicio.nombre.toLowerCase()}',
                      style: textos.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
