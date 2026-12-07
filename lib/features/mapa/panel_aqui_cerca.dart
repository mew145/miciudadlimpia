import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/geo.dart';
import '../../core/iconos.dart';
import '../../core/tema/colores.dart';
import '../../data/consultas.dart';
import '../../data/modelos.dart';
import '../../estado/ajustes.dart';
import '../../estado/mapa_estado.dart';
import '../basurero/pantalla_basurero.dart' show FilaRuta;
import '../comun/componentes.dart';

/// Hoja del mapa: primero dónde tirar la basura, luego qué carro pasa por
/// aquí y, al final, dónde reciclar. Va en la hoja inferior del teléfono o en
/// la barra lateral de escritorio.
class PanelAquiCerca extends StatelessWidget {
  const PanelAquiCerca({
    super.key,
    required this.scroll,
    required this.alElegirPunto,
    required this.alElegirBasurero,
    required this.alPedirUbicacion,
    this.conAsa = false,
  });

  final ScrollController scroll;
  final ValueChanged<PuntoReciclaje> alElegirPunto;
  final ValueChanged<int> alElegirBasurero;

  /// Pide permiso y centra el mapa en el usuario.
  final VoidCallback alPedirUbicacion;
  final bool conAsa;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final estado = context.watch<MapaEstado>();
    final animar = context.watch<Ajustes>().animar(context);

    Widget titulo(String texto) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(texto, style: textos.titleMedium),
    );

    final secciones = <Widget>[
      if (estado.municipales == null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(estado.errorDatos ?? 'Cargando…', style: textos.bodyMedium?.copyWith(color: c.textoSuave)),
        )
      else ...[
        titulo('Basurero más cercano'),
        _Basureros(cercanos: estado.basurerosCercanos, alElegir: alElegirBasurero),
        titulo('El carro pasa por aquí'),
        _Rutas(rutas: estado.rutasPorAqui),
      ],
      titulo('Para reciclar'),
      _Reciclaje(alElegir: alElegirPunto),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        onPressed: () => context.push('/reportar'),
        icon: const Icon(IconosRegular.flag, size: 20),
        label: const Text('Reportar un problema'),
      ),
    ];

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
                padding: const EdgeInsets.fromLTRB(20, 6, 12, 0),
                child: Row(
                  children: [
                    Expanded(child: Text(estado.tituloCerca, style: textos.titleLarge)),
                    if (estado.lugarElegido != null)
                      TextButton(
                        onPressed: estado.olvidarLugar,
                        child: Text(estado.ubicacion != null ? 'Volver a mi ubicación' : 'Volver al centro'),
                      ),
                  ],
                ),
              ),
              if (estado.ubicacion == null) _InvitarUbicacion(alPedir: alPedirUbicacion),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          sliver: SliverList.list(
            children: [
              for (final (i, s) in secciones.indexed)
                !animar || i > 6
                    ? s
                    : s
                          .animate()
                          .fadeIn(duration: 220.ms, delay: (i * 30).ms)
                          .slideY(begin: 0.06, curve: Curves.easeOut),
            ],
          ),
        ),
      ],
    );
  }
}

class _Basureros extends StatelessWidget {
  const _Basureros({required this.cercanos, required this.alElegir});
  final List<ContenedorCercano> cercanos;
  final ValueChanged<int> alElegir;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    if (cercanos.isEmpty) {
      return Text('No hay basureros registrados cerca.', style: textos.bodyMedium?.copyWith(color: c.textoSuave));
    }
    final primero = cercanos.first;
    final b = primero.contenedor;
    final detalle = [?b.capacidad, if (b.zona != null && b.zona!.isNotEmpty) b.zona!].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: c.fondo,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => alElegir(primero.indice),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const SizedBox(width: 40, height: 40, child: MarcadorBasura()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'A ${formatoDistancia(primero.distancia)}',
                          style: textos.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                        if (detalle.isNotEmpty) Text(detalle, style: textos.bodySmall),
                      ],
                    ),
                  ),
                  Icon(IconosRegular.caretRight, size: 18, color: c.textoSuave),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => abrirComoLlegar(context, b.ubicacion),
                icon: Transform.flip(flipX: true, child: const Icon(IconosFill.navigationArrow, size: 18)),
                label: const Text('Cómo llegar'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/reportar?basurero=${primero.indice}'),
                icon: const Icon(IconosRegular.flag, size: 18),
                label: const Text('Reportar'),
              ),
            ),
          ],
        ),
        if (cercanos.length > 1) ...[
          const SizedBox(height: 8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Text('Más cerca:', style: textos.bodySmall),
              for (final otro in cercanos.skip(1))
                TextButton(onPressed: () => alElegir(otro.indice), child: Text(formatoDistancia(otro.distancia))),
            ],
          ),
        ],
      ],
    );
  }
}

class _Rutas extends StatelessWidget {
  const _Rutas({required this.rutas});
  final List<RutaCercana> rutas;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final estado = context.read<MapaEstado>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rutas.isEmpty) ...[
          Text(
            'Ningún recorrido registrado pasa a menos de ${formatoDistancia(MapaEstado.radioRutasCerca)}.',
            style: textos.bodyMedium?.copyWith(color: c.textoSuave),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: () => context.go('/recoleccion'), child: const Text('Ver recolección')),
          ),
        ] else
          for (final rc in rutas.take(3))
            FilaRuta(
              ruta: rc.ruta,
              alTocar: () => estado.resaltarRuta(identical(estado.rutaActiva, rc.ruta) ? null : rc.ruta),
            ),
        const SizedBox(height: 4),
        Text('La Alcaldía no publica horas exactas: saca la basura poco antes del turno.', style: textos.bodySmall),
      ],
    );
  }
}

class _Reciclaje extends StatelessWidget {
  const _Reciclaje({required this.alElegir});
  final ValueChanged<PuntoReciclaje> alElegir;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final estado = context.watch<MapaEstado>();
    final radio = formatoDistancia(context.watch<Ajustes>().radioCercanos.toDouble());
    final cercano = estado.cercanos.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (estado.cargandoPuntos)
          Text('Cargando…', style: textos.bodyMedium?.copyWith(color: c.textoSuave))
        else if (cercano == null)
          Text('No hay puntos de reciclaje a menos de $radio.', style: textos.bodyMedium?.copyWith(color: c.textoSuave))
        else
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => alElegir(cercano.punto),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  IconoCategoria(cercano.punto),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(cercano.punto.nombre, style: textos.titleSmall),
                        Text(
                          // Sin repetir la categoría cuando ya es el nombre.
                          [
                            if (cercano.punto.nombre != cercano.punto.categoria.nombre) cercano.punto.categoria.nombre,
                            if (cercano.punto.zona != null && cercano.punto.zona!.isNotEmpty) cercano.punto.zona!,
                          ].join(', '),
                          style: textos.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(formatoDistancia(cercano.distancia), style: textos.labelMedium),
                ],
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => context.go('/reciclaje'),
            child: const Text('Ver más puntos de reciclaje'),
          ),
        ),
      ],
    );
  }
}

/// Sin ubicación, lo "cercano" es el centro: se invita a activarla.
class _InvitarUbicacion extends StatelessWidget {
  const _InvitarUbicacion({required this.alPedir});
  final VoidCallback alPedir;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final buscando = context.watch<MapaEstado>().estadoUbicacion == EstadoUbicacion.buscando;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.tinte, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(IconosRegular.crosshairSimple, color: c.primarioTexto),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Activa tu ubicación para ver el basurero más cercano a ti.', style: textos.bodyMedium),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: buscando ? null : alPedir,
            child: Text(buscando ? 'Buscando tu ubicación…' : 'Usar mi ubicación'),
          ),
        ],
      ),
    );
  }
}
