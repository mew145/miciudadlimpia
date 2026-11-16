import 'package:flutter/material.dart';

import '../../core/iconos.dart';

import 'package:provider/provider.dart';

import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../../data/modelos.dart';
import '../../estado/mapa_estado.dart';
import '../comun/componentes.dart';

/// Capas del mapa y qué significa cada marcador.
Future<void> mostrarMenuCapas(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    isScrollControlled: true,
    builder: (_) => ChangeNotifierProvider.value(value: context.read<MapaEstado>(), child: const _MenuCapas()),
  );
}

class _MenuCapas extends StatelessWidget {
  const _MenuCapas();

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final estado = context.watch<MapaEstado>();
    final textos = Theme.of(context).textTheme;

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

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Mostrar en el mapa', style: textos.titleLarge),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: estado.capaContenedores,
              onChanged: (_) => estado.alternarContenedores(),
              title: Text('Contenedores de basura', style: textos.titleSmall),
              subtitle: Text(
                '${estado.municipales?.contenedores.length ?? 0} contenedores municipales',
                style: textos.bodySmall,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: estado.capaRutas,
              onChanged: (_) => estado.alternarRutas(),
              title: Text('Rutas del carro basurero', style: textos.titleSmall),
              subtitle: Text('Color según el turno: mañana, tarde o noche', style: textos.bodySmall),
            ),
            if (estado.capaRutas) ...[
              Text('Turno', style: textos.labelMedium),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in [Turno.manana, Turno.tarde, Turno.noche])
                    FilterChip(
                      selected: estado.turnos.contains(t),
                      showCheckmark: false,
                      avatar: Container(
                        width: 16,
                        height: 5,
                        decoration: BoxDecoration(color: c.colorTurno(t), borderRadius: BorderRadius.circular(3)),
                      ),
                      label: Text(t.nombre),
                      selectedColor: c.tinte,
                      side: BorderSide(color: estado.turnos.contains(t) ? c.texto : c.linea),
                      onSelected: (_) => estado.alternarTurno(t),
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
                    FilterChip(
                      selected: estado.servicios.contains(sv),
                      showCheckmark: false,
                      label: Text(sv.nombre),
                      selectedColor: c.tinte,
                      side: BorderSide(color: estado.servicios.contains(sv) ? c.texto : c.linea),
                      onSelected: (_) => estado.alternarServicio(sv),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${estado.rutasVisibles.length} de ${estado.municipales?.rutas.length ?? 0} rutas visibles. '
                'Puerta a puerta: el carro recoge las bolsas de la acera. Contenedores: vacía los basureros de la calle.',
                style: textos.bodySmall,
              ),
              const SizedBox(height: 6),
            ],
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Puntos de reciclaje', style: textos.titleSmall),
              subtitle: Text('Siempre visibles', style: textos.bodySmall),
            ),
            const Divider(height: 24),
            Text('Qué significa cada marcador', style: textos.titleMedium),
            const SizedBox(height: 4),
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
            fila(
              const SizedBox(width: 22, height: 22, child: MarcadorBasura()),
              'Basura común',
              'No es para reciclar.',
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
          ],
        ),
      ),
    );
  }
}
