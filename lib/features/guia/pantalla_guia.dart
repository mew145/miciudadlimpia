import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/iconos.dart';
import '../../core/objetos.dart';
import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../../estado/mapa_estado.dart';
import '../comun/componentes.dart';

/// Filtro del mapa que corresponde a un residuo, si existe.
FiltroResiduo? _filtroPara(TipoResiduo? t) => switch (t) {
  TipoResiduo.plastico => FiltroResiduo.plastico,
  TipoResiduo.papel || TipoResiduo.carton => FiltroResiduo.papelCarton,
  TipoResiduo.vidrio => FiltroResiduo.vidrio,
  TipoResiduo.metal => FiltroResiduo.metal,
  TipoResiduo.electronico || TipoResiduo.pilas => FiltroResiduo.electronico,
  _ => null,
};

void _verEnMapa(BuildContext context, FiltroResiduo filtro) {
  context.read<MapaEstado>().elegirFiltro(filtro);
  context.go('/');
}

class PantallaGuia extends StatefulWidget {
  const PantallaGuia({super.key});

  @override
  State<PantallaGuia> createState() => _PantallaGuiaState();
}

class _PantallaGuiaState extends State<PantallaGuia> {
  final _busqueda = TextEditingController();

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;

    Widget titulo(String texto, {String? detalle}) => Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texto, style: textos.titleLarge),
          if (detalle != null) ...[const SizedBox(height: 4), Text(detalle, style: textos.bodySmall)],
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Qué reciclar')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
            children: [
              // ¿Dónde va esto?
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: c.tinte, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('¿Dónde va esto?', style: textos.titleLarge),
                    const SizedBox(height: 4),
                    Text('Escribe un objeto y te decimos si se recicla y dónde llevarlo.', style: textos.bodyMedium),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _busqueda,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Ej.: caja de leche, foco, pilas',
                        prefixIcon: Icon(IconosRegular.magnifyingGlass, color: c.textoSuave),
                        suffixIcon: _busqueda.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Borrar',
                                onPressed: () => setState(_busqueda.clear),
                                icon: const Icon(IconosRegular.x),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ResultadosObjetos(
                      texto: _busqueda.text,
                      alElegirSugerencia: (s) => setState(() => _busqueda.text = s),
                    ),
                  ],
                ),
              ),

              titulo('Separa en casa en 3 pasos'),
              const _Paso(
                numero: 1,
                titulo: 'Dos bolsas o cajas',
                texto: 'Una para reciclables secos (plástico, papel, vidrio, latas) y otra para lo demás.',
              ),
              const _Paso(
                numero: 2,
                titulo: 'Limpio, seco y aplastado',
                texto: 'Enjuaga los envases, deja secar el papel y aplasta botellas y cajas. Sucio no se recicla.',
              ),
              const _Paso(
                numero: 3,
                titulo: 'Llévalo a su lugar',
                texto: 'Busca en el mapa la isla verde o el contenedor diferenciado más cercano. Electrónicos y pilas, al Punto Verde Central.',
              ),

              titulo('Por material', detalle: 'Toca un material para ver qué va y qué no.'),
              for (final consejo in _consejos) _TarjetaMaterial(consejo: consejo),

              titulo('Aprende más', detalle: 'Videos de la Alcaldía de La Paz y de organizaciones de reciclaje.'),
              SizedBox(
                height: 236,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _videos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) => _TarjetaVideo(video: _videos[i]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultadosObjetos extends StatelessWidget {
  const _ResultadosObjetos({required this.texto, required this.alElegirSugerencia});
  final String texto;
  final ValueChanged<String> alElegirSugerencia;

  static const _sugerencias = ['Caja de leche', 'Pilas', 'Foco', 'Caja de pizza', 'Plastoformo', 'Celular'];

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    if (texto.trim().length < 2) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final s in _sugerencias)
            ActionChip(
              label: Text(s),
              backgroundColor: c.superficie,
              side: BorderSide(color: c.linea),
              onPressed: () => alElegirSugerencia(s),
            ),
        ],
      );
    }
    final resultados = buscarObjeto(texto).take(5).toList();
    if (resultados.isEmpty) {
      return Text(
        'No tenemos "${texto.trim()}" en la lista. Si está limpio y es plástico, papel, vidrio o metal, casi seguro se recicla.',
        style: textos.bodyMedium,
      );
    }
    return Column(children: [for (final o in resultados) _TarjetaObjeto(objeto: o)]);
  }
}

class _TarjetaObjeto extends StatelessWidget {
  const _TarjetaObjeto({required this.objeto});
  final ObjetoCotidiano objeto;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final filtro = _filtroPara(objeto.residuo);
    final (colorDestino, iconoDestino) = switch (objeto.destino) {
      DestinoObjeto.reciclable => (c.abierto, IconosFill.checkCircle),
      DestinoObjeto.puntoVerde => (c.primarioTexto, IconosFill.recycle),
      DestinoObjeto.organico => (c.aviso, IconosFill.carrot),
      DestinoObjeto.basuraComun => (c.error, IconosFill.xCircle),
    };
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (objeto.residuo != null)
            IconoResiduo(objeto.residuo!, tamano: 36)
          else
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: c.pizarra, shape: BoxShape.circle),
              child: Icon(IconosFill.trash, size: 19, color: c.sobrePizarra),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(objeto.nombre, style: textos.titleSmall),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(iconoDestino, size: 16, color: colorDestino),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(objeto.destino.nombre, style: textos.labelMedium?.copyWith(color: colorDestino)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(objeto.consejo, style: textos.bodyMedium),
                if (filtro != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => _verEnMapa(context, filtro),
                    icon: const Icon(IconosRegular.mapTrifold, size: 18),
                    label: const Text('Ver dónde llevarlo'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({required this.numero, required this.titulo, required this.texto});
  final int numero;
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.primario, shape: BoxShape.circle),
            child: Text(
              '$numero',
              style: TextStyle(fontWeight: FontWeight.w800, color: c.sobrePrimario),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: textos.titleSmall),
                const SizedBox(height: 2),
                Text(texto, style: textos.bodyMedium?.copyWith(color: c.textoSuave)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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
    'Envases con restos de comida o aceite, plastoformo, cubiertos y sorbetes descartables.',
    'Vacía, enjuaga y aplasta las botellas para que ocupen menos espacio.',
  ),
  _Consejo(
    TipoResiduo.papel,
    'Hojas, cuadernos, periódicos, revistas, cajas de cartón, maples de huevo y envases de leche o jugo.',
    'Papel higiénico, servilletas usadas, papel plastificado o con grasa, como cajas de pizza manchadas.',
    'Desarma y aplana las cajas. Mantén el papel seco.',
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
    'Latas de pintura o de productos tóxicos, envases de aerosol llenos.',
    'Enjuaga las latas de conserva y aplástalas si puedes.',
  ),
  _Consejo(
    TipoResiduo.electronico,
    'Celulares, cargadores, cables, radios, computadoras y electrodomésticos pequeños. También pilas.',
    'No los dejes en contenedores de la calle: llévalos al Punto Verde Central.',
    'Borra tus datos y quita las pilas antes de entregar el aparato.',
  ),
  _Consejo(
    TipoResiduo.organico,
    'Restos de frutas y verduras, cáscaras de huevo, borra de café, hojas secas.',
    'Carne, huesos, lácteos y aceite: atraen animales y generan malos olores.',
    'Haz compost en casa o en tu huerto. Si no tienes dónde, va con la basura común.',
  ),
];

class _TarjetaMaterial extends StatefulWidget {
  const _TarjetaMaterial({required this.consejo});
  final _Consejo consejo;

  @override
  State<_TarjetaMaterial> createState() => _TarjetaMaterialState();
}

class _TarjetaMaterialState extends State<_TarjetaMaterial> {
  bool _abierta = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final consejo = widget.consejo;
    final filtro = _filtroPara(consejo.tipo);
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: c.superficie,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => setState(() => _abierta = !_abierta),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconoResiduo(consejo.tipo, tamano: 40),
                    const SizedBox(width: 12),
                    Expanded(child: Text(consejo.tipo.nombre, style: textos.titleMedium)),
                    AnimatedRotation(
                      turns: _abierta ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(IconosRegular.caretDown, color: c.textoSuave),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: !_abierta
                      ? const SizedBox(width: double.infinity)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            fila(IconosFill.checkCircle, c.abierto, 'Sí:', consejo.si),
                            fila(IconosFill.xCircle, c.error, 'No:', consejo.no),
                            fila(IconosFill.lightbulb, c.textoSuave, 'Antes de llevarlo:', consejo.preparar),
                            if (filtro != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                                  onPressed: () => _verEnMapa(context, filtro),
                                  icon: const Icon(IconosRegular.mapTrifold, size: 18),
                                  label: const Text('Ver puntos que lo reciben'),
                                ),
                              ),
                          ],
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

class _Video {
  const _Video(this.id, this.titulo, this.canal);
  final String id;
  final String titulo;
  final String canal;
}

// Videos verificados (públicos) el 16/11/2026.
const _videos = [
  _Video('ItccOA75CUs', 'La Paz Recicla', 'La Paz Municipio'),
  _Video('UEXPXCfENqk', 'Familias que separan residuos', 'RedCicla Bolivia'),
  _Video('T-DiEObQO48', 'Planta de reciclaje y plastimadera', 'GAMLP'),
  _Video('5EycjIubTm0', 'Tips para reciclar', 'Green Data'),
  _Video('0FPLncjeSk8', 'La cadena del reciclado del vidrio', 'Ecovidrio'),
];

class _TarjetaVideo extends StatelessWidget {
  const _TarjetaVideo({required this.video});
  final _Video video;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    return SizedBox(
      width: 250,
      child: Material(
        color: c.superficie,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () =>
              launchUrl(Uri.parse('https://www.youtube.com/watch?v=${video.id}'), mode: LaunchMode.externalApplication),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      'https://i.ytimg.com/vi/${video.id}/hqdefault.jpg',
                      fit: BoxFit.cover,
                      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                      errorBuilder: (_, _, _) => ColoredBox(color: c.fondo),
                    ),
                  ),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), shape: BoxShape.circle),
                    child: const Icon(IconosFill.play, color: Colors.white, size: 22),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(video.titulo, style: textos.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(video.canal, style: textos.bodySmall),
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
