import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../core/iconos.dart';

import 'package:provider/provider.dart';

import '../../core/geo.dart';
import '../../core/horario.dart';
import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../../data/consultas.dart';
import '../../data/modelos.dart';
import '../../estado/ajustes.dart';
import '../../estado/mapa_estado.dart';
import '../comun/componentes.dart';

/// Puntos de reciclaje cercanos con filtro por material (pestaña Reciclaje).
class PanelCercanos extends StatelessWidget {
  const PanelCercanos({super.key, required this.scroll, required this.alElegir, this.conAsa = false});
  final ScrollController scroll;
  final ValueChanged<PuntoReciclaje> alElegir;
  final bool conAsa;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final estado = context.watch<MapaEstado>();
    final ajustes = context.watch<Ajustes>();
    final textos = Theme.of(context).textTheme;
    final cercanos = estado.cercanos;
    final radio = formatoDistancia(ajustes.radioCercanos.toDouble());

    return CustomScrollView(
      controller: scroll,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (conAsa)
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(color: c.linea, borderRadius: BorderRadius.circular(99)),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(child: Text(estado.tituloCerca, style: textos.titleLarge)),
                    Text('Radio de $radio', style: textos.bodySmall),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    _AccesoRapido(
                      icono: IconosRegular.mapTrifold,
                      texto: 'Ver en el mapa',
                      alTocar: () {
                        estado.verReciclajeEnMapa(estado.filtro);
                        context.go('/');
                      },
                    ),
                    const SizedBox(width: 8),
                    _AccesoRapido(
                      icono: IconosRegular.mapPinPlus,
                      texto: 'Registrar punto',
                      alTocar: () => context.push('/punto-nuevo'),
                    ),
                  ],
                ),
              ),
              const _FiltrosMaterial(),
              if (estado.errorPuntos != null) _Aviso(icono: IconosRegular.wifiSlash, texto: estado.errorPuntos!),
            ],
          ),
        ),
        if (estado.cargandoPuntos)
          const SliverToBoxAdapter(child: _EsqueletoLista())
        else if (cercanos.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Text(
                estado.filtro == FiltroResiduo.todo
                    ? 'No hay puntos de reciclaje a menos de $radio. Puedes ampliar el radio en Ajustes.'
                    : 'Ningún punto a menos de $radio recibe ${estado.filtro.nombre.toLowerCase()}. Amplía el radio en Ajustes o elige otro material.',
                style: textos.bodyMedium?.copyWith(color: c.textoSuave),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            sliver: SliverList.builder(
              itemCount: cercanos.length,
              itemBuilder: (context, i) {
                final fila = _FilaPunto(cercano: cercanos[i], alTocar: () => alElegir(cercanos[i].punto));
                if (!ajustes.animar(context) || i > 6) return fila;
                return fila
                    .animate()
                    .fadeIn(duration: 220.ms, delay: (i * 35).ms)
                    .slideY(begin: 0.08, curve: Curves.easeOut);
              },
            ),
          ),
      ],
    );
  }
}

class _AccesoRapido extends StatelessWidget {
  const _AccesoRapido({required this.icono, required this.texto, required this.alTocar});
  final IconData icono;
  final String texto;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Expanded(
      child: Material(
        color: c.tinte,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: alTocar,
          child: SizedBox(
            height: 48,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icono, size: 19, color: c.primarioTexto),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    texto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.primarioTexto),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilaPunto extends StatelessWidget {
  const _FilaPunto({required this.cercano, required this.alTocar});
  final PuntoCercano cercano;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final p = cercano.punto;
    final estado = estadoApertura(p.horario, DateTime.now());
    final hora24 = context.watch<Ajustes>().hora24;
    final colorEstado = estado.tipo == TipoApertura.cerrado ? c.aviso : c.abierto;
    // Sin repetir la categoría cuando ya es el nombre ("Contenedor diferenciado").
    final subtitulo = [
      if (p.nombre != p.categoria.nombre) p.categoria.nombre,
      if (p.zona != null && p.zona!.isNotEmpty) p.zona,
    ].join(', ');

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: alTocar,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconoCategoria(p),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Text(p.nombre, style: textos.titleSmall)),
                      const SizedBox(width: 8),
                      Text(
                        formatoDistancia(cercano.distancia),
                        style: textos.labelMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(subtitulo, style: textos.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          textoEstado(estado, hora24: hora24),
                          style: textos.labelMedium?.copyWith(color: colorEstado),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        label: 'Recibe ${residuosVisibles(p.tipos).map((t) => t.nombre.toLowerCase()).join(', ')}',
                        child: ExcludeSemantics(child: PilaResiduos(residuosVisibles(p.tipos), tamano: 20)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto});
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.fondo, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icono, size: 18, color: c.textoSuave),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: Theme.of(context).textTheme.bodySmall)),
        ],
      ),
    );
  }
}

/// Esqueleto de carga con la forma de las filas reales.
class _EsqueletoLista extends StatelessWidget {
  const _EsqueletoLista();

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    Widget barra(double ancho, double alto) => Container(
      width: ancho,
      height: alto,
      decoration: BoxDecoration(color: c.fondo, borderRadius: BorderRadius.circular(6)),
    );
    final filas = Column(
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                barra(40, 40),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    barra(180, 14),
                    const SizedBox(height: 8),
                    barra(120, 12),
                    const SizedBox(height: 8),
                    barra(150, 12),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
    if (!context.read<Ajustes>().animar(context)) return filas;
    return filas.animate(onPlay: (a) => a.repeat(reverse: true)).fade(begin: 0.55, end: 1, duration: 700.ms);
  }
}

/// Chips de material: filtran la lista (y el mapa, al tocar "Ver en el mapa").
class _FiltrosMaterial extends StatelessWidget {
  const _FiltrosMaterial();

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<MapaEstado>();
    final c = context.colores;
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        itemCount: FiltroResiduo.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final f = FiltroResiduo.values[i];
          final activo = estado.filtro == f;
          return FilterChip(
            selected: activo,
            showCheckmark: false,
            avatar: f.representante == null ? null : IconoResiduo(f.representante!, tamano: 22),
            label: Text(f.nombre),
            side: BorderSide(color: activo ? c.texto : c.linea, width: activo ? 1.5 : 1),
            onSelected: (_) => estado.elegirFiltro(f),
          );
        },
      ),
    );
  }
}
