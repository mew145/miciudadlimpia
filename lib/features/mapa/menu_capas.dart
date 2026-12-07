import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/geo.dart';
import '../../core/iconos.dart';
import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../../data/modelos.dart';
import '../../estado/mapa_estado.dart';
import '../comun/componentes.dart';
import '../rutas/lista_rutas_zona.dart';

/// Qué se ve en el mapa. Por defecto solo los puntos de reciclaje: rutas y
/// basureros se encienden aquí, para que el mapa no se sature.
Future<void> mostrarMenuCapas(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => ChangeNotifierProvider.value(
      value: context.read<MapaEstado>(),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        builder: (context, scroll) => _MenuCapas(scroll: scroll),
      ),
    ),
  );
}

class _MenuCapas extends StatelessWidget {
  const _MenuCapas({required this.scroll});
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final estado = context.watch<MapaEstado>();
    final textos = Theme.of(context).textTheme;

    Widget seccion(String titulo, String detalle, Widget? accion) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: textos.titleMedium),
                const SizedBox(height: 2),
                Text(detalle, style: textos.bodySmall),
              ],
            ),
          ),
          ?accion,
        ],
      ),
    );

    Widget chip({required bool activo, required String texto, required VoidCallback alTocar, Widget? avatar}) =>
        FilterChip(
          selected: activo,
          showCheckmark: false,
          avatar: avatar,
          label: Text(texto),
          selectedColor: c.tinte,
          backgroundColor: c.superficie,
          side: BorderSide(color: activo ? c.texto : c.linea, width: activo ? 1.5 : 1),
          onSelected: (_) => alTocar(),
        );

    final todasRutas = estado.municipales?.rutas.length ?? 0;
    final turnosRuta = [Turno.manana, Turno.tarde, Turno.noche];

    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        Text('Qué ver en el mapa', style: textos.titleLarge),

        // Basureros
        seccion(
          'Basureros de basura común',
          '${estado.municipales?.contenedores.length ?? 0} contenedores municipales. No son para reciclar.',
          Switch(value: estado.capaBasureros, onChanged: (_) => estado.alternarBasureros()),
        ),

        // Rutas
        seccion(
          'Rutas del carro basurero',
          estado.capaRutas
              ? '${estado.rutasVisibles.length} de $todasRutas rutas visibles.'
              : 'Enciende las que pasan cerca o elige un turno.',
          estado.capaRutas ? TextButton(onPressed: estado.ocultarRutas, child: const Text('Ocultar todas')) : null,
        ),
        Wrap(
          children: [
            chip(
              activo: estado.capaRutasCerca,
              texto: 'Las que pasan a menos de ${formatoDistancia(MapaEstado.radioRutasCerca)}',
              avatar: Icon(IconosFill.truck, size: 18, color: c.texto),
              alTocar: estado.alternarRutasCerca,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text('Turno completo', style: textos.labelMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in turnosRuta)
              chip(
                activo: estado.turnos.contains(t),
                texto: t.nombre,
                avatar: Container(
                  width: 16,
                  height: 5,
                  decoration: BoxDecoration(color: c.colorTurno(t), borderRadius: BorderRadius.circular(3)),
                ),
                alTocar: () => estado.alternarTurno(t),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text('Servicio', style: textos.labelMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sv in ServicioRuta.values)
              chip(activo: estado.servicios.contains(sv), texto: sv.nombre, alTocar: () => estado.alternarServicio(sv)),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Puerta a puerta: el carro recoge las bolsas que dejas en la acera. Contenedores: vacía los basureros de la calle. '
          'O elige zonas una por una en la lista de abajo.',
          style: textos.bodySmall,
        ),
        const SizedBox(height: 16),
        const ListaRutasZona(),
        const Divider(height: 40),
        // Puntos de reciclaje
        seccion(
          'Puntos de reciclaje',
          'Toca para mostrar u ocultar cada tipo.',
          Switch(value: estado.capaReciclaje, onChanged: (_) => estado.alternarReciclaje()),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            chip(
              activo: estado.categoriaVisible(CategoriaPunto.puntoVerde),
              texto: 'Punto verde',
              avatar: Icon(IconosFill.recycle, size: 18, color: c.primarioTexto),
              alTocar: () => estado.alternarCategoria(CategoriaPunto.puntoVerde),
            ),
            chip(
              activo: estado.categoriaVisible(CategoriaPunto.islaVerde),
              texto: 'Islas verdes',
              avatar: const PilaResiduos([TipoResiduo.plastico, TipoResiduo.papel], tamano: 18),
              alTocar: () => estado.alternarCategoria(CategoriaPunto.islaVerde),
            ),
            chip(
              activo: estado.categoriaVisible(CategoriaPunto.contenedorDiferenciado),
              texto: 'Contenedores diferenciados',
              avatar: const IconoResiduo(TipoResiduo.plastico, tamano: 18),
              alTocar: () => estado.alternarCategoria(CategoriaPunto.contenedorDiferenciado),
            ),
            chip(
              activo: estado.categoriaVisible(CategoriaPunto.centroAcopio),
              texto: 'Centros de acopio y otros',
              avatar: Icon(IconosRegular.mapPin, size: 18, color: c.texto),
              alTocar: () => estado.alternarCategoria(CategoriaPunto.centroAcopio),
            ),
          ],
        ),
        const Divider(height: 40),
        Text('Qué significa cada marcador', style: textos.titleMedium),
        const SizedBox(height: 4),
        _Leyenda(c: c, textos: textos),
      ],
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda({required this.c, required this.textos});
  final ColoresApp c;
  final TextTheme textos;

  @override
  Widget build(BuildContext context) {
    Widget fila(Widget muestra, String titulo, String detalle) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 64, child: Center(child: muestra)),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '$titulo. ', style: textos.titleSmall),
                  TextSpan(text: detalle, style: textos.bodyMedium),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return Column(
      children: [
        fila(
          const SizedBox(width: 22, height: 22, child: MarcadorBasura()),
          'Basurero de basura común',
          'Tócalo para ver su capacidad, cómo llegar y qué carro pasa. No es para reciclar.',
        ),
        fila(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final color in [c.turnoManana, c.turnoTarde, c.turnoNoche]) ...[
                Container(
                  width: 14,
                  height: 5,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
                ),
                const SizedBox(width: 3),
              ],
            ],
          ),
          'Rutas del carro',
          'Ámbar en la mañana, naranja en la tarde e índigo en la noche.',
        ),
        fila(
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: c.primario, borderRadius: BorderRadius.circular(11)),
            child: Icon(IconosFill.recycle, size: 19, color: c.sobrePrimario),
          ),
          'Punto verde',
          'Recibe casi todos los materiales, con horario de atención.',
        ),
        fila(
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: c.superficie,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: c.primario, width: 2),
            ),
            child: const PilaResiduos([TipoResiduo.plastico, TipoResiduo.papel, TipoResiduo.vidrio], tamano: 20),
          ),
          'Isla verde',
          'Un contenedor por material, disponible todo el día.',
        ),
        fila(
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: c.superficie,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: c.linea),
            ),
            child: const PilaResiduos([TipoResiduo.plastico, TipoResiduo.papel], tamano: 20),
          ),
          'Contenedor diferenciado',
          'Solo recibe los materiales que muestra.',
        ),
      ],
    );
  }
}
