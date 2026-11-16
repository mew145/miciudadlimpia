import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/iconos.dart';

import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../comun/componentes.dart';

class _Consejo {
  const _Consejo(this.tipo, this.si, this.no, this.preparar);
  final TipoResiduo tipo;
  final String si;
  final String no;
  final String preparar;
}

const _consejos = [
  _Consejo(
    TipoResiduo.plastico,
    'Botellas de refresco y agua, envases de shampoo y detergente, bolsas limpias, tapas.',
    'Envases con restos de comida o aceite, plastoformo sucio, juguetes con partes metálicas.',
    'Vacía, enjuaga y aplasta las botellas para que ocupen menos espacio.',
  ),
  _Consejo(
    TipoResiduo.papel,
    'Hojas, cuadernos, periódicos, revistas, cajas de cartón y envases de huevo.',
    'Papel higiénico, servilletas usadas, papel plastificado o con grasa, como cajas de pizza manchadas.',
    'Dobla o desarma las cajas. Mantén el papel seco.',
  ),
  _Consejo(
    TipoResiduo.vidrio,
    'Botellas y frascos de vidrio de cualquier color.',
    'Vidrios de ventana, espejos, focos, vasos rotos y cerámica.',
    'Quita las tapas y enjuaga. No hace falta quitar las etiquetas.',
  ),
  _Consejo(
    TipoResiduo.metal,
    'Latas de bebida y de conserva, tapas metálicas, papel aluminio limpio.',
    'Latas de pintura o con productos tóxicos, envases de aerosol llenos.',
    'Enjuaga las latas de conserva y aplástalas si puedes.',
  ),
  _Consejo(
    TipoResiduo.electronico,
    'Celulares, cargadores, cables, radios, computadoras y electrodomésticos pequeños.',
    'No los dejes en contenedores de la calle: llévalos al Punto Verde Central.',
    'Borra tus datos y quita las pilas antes de entregar el aparato.',
  ),
  _Consejo(
    TipoResiduo.organico,
    'Restos de frutas y verduras, cáscaras de huevo, borra de café, hojas secas.',
    'Carne, huesos, lácteos y aceite: atraen animales y generan malos olores.',
    'Puedes hacer compost en casa o en tu huerto. Va con la basura común si no tienes dónde.',
  ),
];

class PantallaGuia extends StatelessWidget {
  const PantallaGuia({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          tooltip: 'Volver',
          icon: const Icon(IconosRegular.caretLeft),
        ),
        title: const Text('Qué reciclar'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Text(
                'Separa en casa y lleva cada material al contenedor de su color. Si un envase está muy sucio, va con la basura común.',
                style: textos.bodyLarge?.copyWith(color: c.textoSuave),
              ),
              const SizedBox(height: 18),
              for (final consejo in _consejos) ...[_TarjetaConsejo(consejo: consejo), const SizedBox(height: 12)],
            ],
          ),
        ),
      ),
    );
  }
}

class _TarjetaConsejo extends StatelessWidget {
  const _TarjetaConsejo({required this.consejo});
  final _Consejo consejo;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    Widget fila(IconData icono, Color color, String titulo, String texto) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '$titulo ', style: textos.titleSmall),
                  TextSpan(text: texto, style: textos.bodyMedium),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconoResiduo(consejo.tipo, tamano: 40),
              const SizedBox(width: 12),
              Text(consejo.tipo.nombre, style: textos.titleLarge),
            ],
          ),
          fila(IconosFill.checkCircle, c.abierto, 'Sí:', consejo.si),
          fila(IconosFill.xCircle, c.error, 'No:', consejo.no),
          fila(IconosFill.lightbulb, c.textoSuave, 'Antes de llevarlo:', consejo.preparar),
        ],
      ),
    );
  }
}
