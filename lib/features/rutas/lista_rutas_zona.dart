import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/iconos.dart';
import '../../core/tema/colores.dart';
import '../../estado/mapa_estado.dart';

/// Las rutas con nombre de la Alcaldía, cada una con su color, para mostrarlas
/// en el mapa una por una (como la leyenda del mapa municipal).
class ListaRutasZona extends StatelessWidget {
  const ListaRutasZona({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<MapaEstado>();
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final rutas = estado.rutasConNombre;
    final todas = rutas.isNotEmpty && rutas.every(estado.estaFijada);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Rutas por zona', style: textos.titleMedium)),
            TextButton(
              onPressed: todas ? estado.soltarTodasConNombre : estado.fijarTodasConNombre,
              child: Text(todas ? 'Ninguna' : 'Todas'),
            ),
          ],
        ),
        Text('Toca una zona para ver su ruta en el mapa.', style: textos.bodySmall),
        const SizedBox(height: 8),
        for (final r in rutas)
          Semantics(
            checked: estado.estaFijada(r),
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => estado.alternarRutaFijada(r),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 6,
                      decoration: BoxDecoration(color: estado.colorRuta(r), borderRadius: BorderRadius.circular(3)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.titulo, style: textos.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                          Text(
                            'Turno ${r.turno.nombre.toLowerCase()}, ${r.tipoServicio.nombre.toLowerCase()}',
                            style: textos.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 160),
                      child: estado.estaFijada(r)
                          ? Icon(IconosFill.checkCircle, key: const ValueKey(1), color: c.primarioTexto)
                          : Icon(IconosRegular.circle, key: const ValueKey(0), color: c.linea),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
