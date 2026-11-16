import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';

import '../../core/iconos.dart';

import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/geo.dart';
import '../../core/horario.dart';
import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../../data/modelos.dart';
import '../../estado/ajustes.dart';
import '../../estado/mapa_estado.dart';
import '../../estado/sesion.dart';
import '../comun/componentes.dart';
import '../mapa/mapa_base.dart';

class PantallaDetalle extends StatefulWidget {
  const PantallaDetalle({super.key, required this.idPunto});
  final String idPunto;

  @override
  State<PantallaDetalle> createState() => _PantallaDetalleState();
}

class _PantallaDetalleState extends State<PantallaDetalle> {
  final _mapa = MapController();

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<MapaEstado>();
    final punto = estado.puntos.where((p) => p.id == widget.idPunto).firstOrNull;
    final c = context.colores;

    if (punto == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            estado.cargandoPuntos ? 'Cargando el punto…' : 'Este punto ya no existe o fue retirado del mapa.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      );
    }

    final ancho = MediaQuery.sizeOf(context).width >= 900;
    final contenido = _Contenido(punto: punto);
    final mapa = IgnorePointer(
      child: MapaBase(
        controlador: _mapa,
        alTocarPunto: (_) {},
        puntoSeleccionado: punto,
        centroInicial: punto.ubicacion,
        zoomInicial: 17,
      ),
    );

    if (ancho) {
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
                      const Padding(padding: EdgeInsets.all(12), child: _BotonVolver(plano: true)),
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
              child: _Contenido(punto: punto, scroll: scroll, conAsa: true),
            ),
          ),
          Positioned(left: 16, top: MediaQuery.paddingOf(context).top + 12, child: const _BotonVolver()),
        ],
      ),
    );
  }
}

class _BotonVolver extends StatelessWidget {
  const _BotonVolver({this.plano = false});
  final bool plano;

  @override
  Widget build(BuildContext context) {
    if (plano) {
      return IconButton(
        onPressed: () => context.pop(),
        tooltip: 'Volver al mapa',
        icon: const Icon(IconosRegular.caretLeft),
      );
    }
    return BotonFlotante(icono: IconosRegular.caretLeft, etiqueta: 'Volver al mapa', alPresionar: () => context.pop());
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.punto, this.scroll, this.conAsa = false});
  final PuntoReciclaje punto;
  final ScrollController? scroll;
  final bool conAsa;

  Future<void> _comoLlegar(BuildContext context) async {
    final destino = '${punto.ubicacion.latitude},${punto.ubicacion.longitude}';
    final url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$destino&travelmode=walking');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication) && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No hay una app de mapas para abrir la ruta.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final estado = context.watch<MapaEstado>();
    final hora24 = context.watch<Ajustes>().hora24;
    final apertura = estadoApertura(punto.horario, DateTime.now());
    final distancia = formatoDistancia(distanciaMetros(estado.referencia, punto.ubicacion));
    final minutosAPie = (distanciaMetros(estado.referencia, punto.ubicacion) / 75).ceil();
    final tipos = residuosVisibles(punto.tipos);
    final abierto = apertura.tipo != TipoApertura.cerrado;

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
            Icon(IconosFill.recycle, size: 18, color: c.primarioTexto),
            const SizedBox(width: 6),
            Text(punto.categoria.nombre, style: textos.labelMedium?.copyWith(color: c.primarioTexto)),
          ],
        ),
        const SizedBox(height: 6),
        Text(punto.nombre, style: textos.headlineMedium),
        const SizedBox(height: 6),
        Text(
          [
            if (punto.direccion != null && punto.direccion!.isNotEmpty) punto.direccion!,
            estado.ubicacion == null
                ? 'A $distancia del centro.'
                : 'A $distancia de ti, unos $minutosAPie minutos a pie.',
          ].join('. ').replaceAll('..', '.'),
          style: textos.bodyLarge?.copyWith(color: c.textoSuave),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: abierto ? c.tinte : c.fondo, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: abierto ? c.abierto : c.aviso, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(textoEstado(apertura, hora24: hora24), style: textos.titleSmall),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _comoLlegar(context),
                icon: Transform.flip(flipX: true, child: const Icon(IconosFill.navigationArrow, size: 20)),
                label: const Text('Cómo llegar'),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 52,
              child: OutlinedButton(
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          '${punto.nombre}\n${punto.direccion ?? ''}\nhttps://www.openstreetmap.org/?mlat=${punto.ubicacion.latitude}&mlon=${punto.ubicacion.longitude}#map=18/${punto.ubicacion.latitude}/${punto.ubicacion.longitude}',
                    ),
                  );
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('Ubicación copiada. Puedes pegarla en un mensaje.')));
                },
                style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                child: const Icon(
                  IconosRegular.shareNetwork,
                  size: 22,
                  semanticLabel: 'Copiar ubicación para compartir',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        Text('Qué recibe', style: textos.titleMedium),
        const SizedBox(height: 10),
        if (tipos.isEmpty)
          Text('Sin información de materiales todavía.', style: textos.bodyMedium?.copyWith(color: c.textoSuave))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in tipos)
                Container(
                  padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.linea),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconoResiduo(t, tamano: 28),
                      const SizedBox(width: 10),
                      Text(t.nombre, style: textos.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
            ],
          ),
        if (!punto.materialesVerificados) ...[
          const SizedBox(height: 10),
          Text(
            'Materiales habituales para este tipo de contenedor. Revisa la etiqueta del contenedor antes de depositar.',
            style: textos.bodySmall,
          ),
        ],
        const SizedBox(height: 26),
        Text('Horario de atención', style: textos.titleMedium),
        const SizedBox(height: 8),
        for (final linea in resumenHorario(punto.horario, hora24: hora24))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(linea, style: textos.bodyLarge),
          ),
        const SizedBox(height: 22),
        const Divider(),
        const SizedBox(height: 12),
        Text(
          [
            'Información: ${punto.fuente.descripcion}',
            if (punto.actualizadoEn != null) 'actualizada el ${_fecha(punto.actualizadoEn!)}',
          ].join(', ').replaceFirst(RegExp(r'$'), '.'),
          style: textos.bodySmall,
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.push('/reportar?punto=${punto.id}'),
            icon: const Icon(IconosRegular.flag, size: 20),
            label: const Text('Reportar un problema con este punto'),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
          ),
        ),
        if (context.watch<SesionEstado>().esAdmin)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => context.push('/editar/${punto.id}'),
              icon: const Icon(IconosRegular.pencilSimple, size: 20),
              label: const Text('Editar este punto (administrador)'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
            ),
          ),
      ],
    );
  }
}

String _fecha(DateTime f) {
  const meses = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  return '${f.day} de ${meses[f.month - 1]} de ${f.year}';
}
