import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../core/iconos.dart';

import 'package:provider/provider.dart';

import '../../core/geo.dart';
import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../../estado/ajustes.dart';
import '../../servicios/notificaciones.dart';
import '../comun/componentes.dart';

class PantallaAjustes extends StatelessWidget {
  const PantallaAjustes({super.key});

  @override
  Widget build(BuildContext context) {
    final a = context.watch<Ajustes>();
    final c = context.colores;
    final textos = Theme.of(context).textTheme;

    Widget seccion(String titulo, List<Widget> hijos) => Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(titulo, style: textos.titleSmall?.copyWith(color: c.textoSuave)),
          ),
          // Material (no un fondo pintado) para que se vea el efecto al tocar.
          Material(
            color: c.superficie,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: hijos),
            ),
          ),
        ],
      ),
    );

    Widget interruptor(String titulo, String detalle, bool valor, ValueChanged<bool> cambiar) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: valor,
      onChanged: cambiar,
      title: Text(titulo, style: textos.titleSmall),
      subtitle: Text(detalle, style: textos.bodySmall),
    );

    Widget etiqueta(String texto) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Text(texto, style: textos.titleSmall),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => volverOIrAlMapa(context),
          tooltip: 'Volver',
          icon: const Icon(IconosRegular.caretLeft),
        ),
        title: const Text('Ajustes'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              seccion('Apariencia', [
                etiqueta('Tema'),
                Segmentos<ThemeMode>(
                  valor: a.tema,
                  opciones: const {ThemeMode.system: 'Sistema', ThemeMode.light: 'Claro', ThemeMode.dark: 'Oscuro'},
                  cambiar: (v) => a.nuevoTema = v,
                ),
                etiqueta('Color de la app'),
                Wrap(
                  spacing: 12,
                  children: [
                    for (final ac in Acento.values)
                      Semantics(
                        label: '${ac.nombre}, ${ac.descripcion}',
                        selected: a.acento == ac,
                        button: true,
                        child: InkWell(
                          onTap: () => a.nuevoAcento = ac,
                          borderRadius: BorderRadius.circular(14),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 48,
                            height: 48,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: a.acento == ac ? c.texto : Colors.transparent, width: 3),
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: c.oscuro ? ac.oscuro : ac.claro,
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${a.acento.nombre}, ${a.acento.descripcion}', style: textos.bodySmall),
                ),
                etiqueta('Tamaño del texto'),
                Segmentos<double>(
                  valor: a.escalaTexto,
                  opciones: {0.9: 'Pequeño', 1.0: 'Normal', 1.15: 'Grande'},
                  cambiar: (v) => a.nuevaEscalaTexto = v,
                ),
                const SizedBox(height: 6),
                interruptor(
                  'Alto contraste',
                  'Bordes y textos más marcados',
                  a.altoContraste,
                  (v) => a.nuevoAltoContraste = v,
                ),
                interruptor(
                  'Reducir animaciones',
                  'Quita transiciones y efectos del mapa',
                  a.reducirAnimaciones,
                  (v) => a.nuevoReducirAnimaciones = v,
                ),
              ]),
              seccion('Mapa', [
                etiqueta('Estilo del mapa'),
                Segmentos<EstiloMapa>(
                  valor: a.estiloMapa,
                  opciones: const {
                    EstiloMapa.automatico: 'Automático',
                    EstiloMapa.claro: 'Claro',
                    EstiloMapa.oscuro: 'Oscuro',
                    EstiloMapa.estandar: 'OSM',
                  },
                  cambiar: (v) => a.nuevoEstiloMapa = v,
                ),
                etiqueta('Buscar puntos cercanos en'),
                Segmentos<int>(
                  valor: a.radioCercanos,
                  opciones: {for (final r in Ajustes.radios) r: formatoDistancia(r.toDouble())},
                  cambiar: (v) => a.nuevoRadioCercanos = v,
                ),
                etiqueta('Material al abrir la app'),
                DropdownButtonFormField<FiltroResiduo>(
                  initialValue: a.filtroInicial,
                  items: [for (final f in FiltroResiduo.values) DropdownMenuItem(value: f, child: Text(f.nombre))],
                  onChanged: (v) => a.nuevoFiltroInicial = v ?? FiltroResiduo.todo,
                ),
                const SizedBox(height: 6),
                interruptor(
                  'Mostrar basureros al abrir',
                  'Contenedores de basura común',
                  a.capaBasureros,
                  (v) => a.nuevaCapaBasureros = v,
                ),
                interruptor(
                  'Mostrar rutas cercanas al abrir',
                  'Recorridos del carro a menos de 200 m',
                  a.capaRutasCerca,
                  (v) => a.nuevaCapaRutasCerca = v,
                ),
                interruptor(
                  'Formato de 24 horas',
                  'Ejemplo: 18:30 en vez de 6:30 p. m.',
                  a.hora24,
                  (v) => a.nuevaHora24 = v,
                ),
              ]),
              seccion('Avisos', [
                interruptor(
                  'Avisos de la ciudad',
                  'Campañas y cambios en la recolección',
                  a.avisosGenerales,
                  (v) => a.nuevosAvisosGenerales = v,
                ),
                interruptor(
                  'Mis puntos',
                  'Cuando aprueban o rechazan un punto que registraste',
                  a.avisosMisPuntos,
                  (v) => a.nuevosAvisosMisPuntos = v,
                ),
                if (kIsWeb && Notificaciones.disponibleEnWeb && a.avisosGenerales)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () async {
                        final ok = await Notificaciones.activarEnWeb();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok ? 'Listo: este navegador recibirá los avisos de la ciudad.' : 'El navegador no dio permiso. Puedes activarlo en el candado de la barra de direcciones.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(IconosRegular.bell, size: 20),
                      label: const Text('Permitir avisos en este navegador'),
                    ),
                  ),
              ]),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Mapa: © colaboradores de OpenStreetMap. Contenedores, rutas y puntos verdes: Gobierno Autónomo Municipal de La Paz, SIT. Íconos: Phosphor Icons.',
                  style: textos.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
