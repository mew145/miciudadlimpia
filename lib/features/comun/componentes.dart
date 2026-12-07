import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/iconos.dart';

import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../../data/modelos.dart';

/// Círculo de color con el ícono del residuo.
class IconoResiduo extends StatelessWidget {
  const IconoResiduo(this.tipo, {super.key, this.tamano = 24, this.borde});
  final TipoResiduo tipo;
  final double tamano;
  final Color? borde;

  @override
  Widget build(BuildContext context) {
    final v = VisualResiduo.de(tipo);
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: v.color,
        shape: BoxShape.circle,
        border: borde == null ? null : Border.all(color: borde!, width: 2),
      ),
      alignment: Alignment.center,
      child: Icon(v.icono, size: tamano * 0.55, color: v.tinta),
    );
  }
}

/// Íconos de residuo encimados, como en los marcadores del mapa.
class PilaResiduos extends StatelessWidget {
  const PilaResiduos(this.tipos, {super.key, this.tamano = 24});
  final List<TipoResiduo> tipos;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final fondo = context.colores.superficie;
    final paso = tamano * 0.62;
    return SizedBox(
      width: tamano + paso * (tipos.length - 1).clamp(0, 99),
      height: tamano,
      child: Stack(
        children: [
          for (final (i, t) in tipos.indexed)
            Positioned(
              left: i * paso,
              child: IconoResiduo(t, tamano: tamano, borde: fondo),
            ),
        ],
      ),
    );
  }
}

/// Marcador de un punto de reciclaje según su categoría.
class MarcadorPunto extends StatelessWidget {
  const MarcadorPunto({super.key, required this.punto, this.conEtiqueta = true, this.seleccionado = false});
  final PuntoReciclaje punto;
  final bool conEtiqueta;
  final bool seleccionado;

  static const alto = 56.0;
  static const ancho = 150.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final sombra = [BoxShadow(color: c.sombra, blurRadius: 10, offset: const Offset(0, 3))];
    final Widget figura;
    if (punto.categoria == CategoriaPunto.puntoVerde) {
      figura = Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: c.primario,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: c.superficie, width: 3),
          boxShadow: sombra,
        ),
        child: Icon(IconosFill.recycle, size: 22, color: c.sobrePrimario),
      );
    } else {
      final esIsla = punto.categoria == CategoriaPunto.islaVerde;
      figura = Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: c.superficie,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: esIsla ? c.primario : c.linea, width: esIsla ? 2 : 1),
          boxShadow: sombra,
        ),
        child: PilaResiduos(residuosVisibles(punto.tipos), tamano: 22),
      );
    }
    final etiqueta = switch (punto.categoria) {
      CategoriaPunto.puntoVerde => punto.nombre,
      CategoriaPunto.islaVerde => 'Isla verde',
      _ => null,
    };
    // La figura queda centrada en el punto del mapa; la etiqueta va debajo en
    // un Stack, así un texto más grande nunca desborda el marcador.
    return SizedBox(
      width: ancho,
      height: alto,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          AnimatedScale(scale: seleccionado ? 1.15 : 1, duration: const Duration(milliseconds: 180), child: figura),
          if (conEtiqueta && etiqueta != null)
            Positioned(
              top: alto / 2 + 22,
              left: 0,
              right: 0,
              child: Text(
                textAlign: TextAlign.center,
                etiqueta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: c.texto,
                  shadows: [
                    Shadow(color: c.fondo, blurRadius: 2),
                    Shadow(color: c.fondo, blurRadius: 4),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Contenedor de basura común (no reciclable).
class MarcadorBasura extends StatelessWidget {
  const MarcadorBasura({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return LayoutBuilder(
      // El ícono crece con el marcador (20 px en el mapa, más grande en listas).
      builder: (context, medidas) => Container(
        decoration: BoxDecoration(
          color: c.pizarra,
          shape: BoxShape.circle,
          border: Border.all(color: c.superficie, width: 2),
        ),
        child: Icon(
          IconosFill.trash,
          size: medidas.maxWidth.isFinite ? medidas.maxWidth * 0.5 : 10,
          color: c.sobrePizarra,
        ),
      ),
    );
  }
}

/// Grupo de contenedores de basura común con el número.
class GrupoBasura extends StatelessWidget {
  const GrupoBasura(this.cantidad, {super.key});
  final int cantidad;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    // FittedBox evita desbordes si el espacio del grupo queda justo.
    return Semantics(
      label: '$cantidad contenedores de basura común',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          height: 30,
          padding: const EdgeInsets.only(left: 7, right: 9),
          decoration: BoxDecoration(
            color: c.pizarra,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: c.superficie, width: 2.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(IconosFill.trash, size: 13, color: c.sobrePizarra),
              const SizedBox(width: 4),
              Text(
                '$cantidad',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: c.sobrePizarra,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botón cuadrado flotante sobre el mapa.
class BotonFlotante extends StatelessWidget {
  const BotonFlotante({super.key, required this.icono, required this.etiqueta, required this.alPresionar, this.color});
  final IconData icono;
  final String etiqueta;
  final VoidCallback alPresionar;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Tooltip(
      message: etiqueta,
      child: Material(
        color: c.superficie,
        elevation: 0,
        shadowColor: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: alPresionar,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: c.sombra, blurRadius: 20, offset: const Offset(0, 6))],
            ),
            child: Semantics(
              button: true,
              label: etiqueta,
              child: Icon(icono, size: 24, color: color ?? c.texto),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ícono de la categoría para listas (mismo lenguaje que el marcador).
class IconoCategoria extends StatelessWidget {
  const IconoCategoria(this.punto, {super.key});
  final PuntoReciclaje punto;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final esPv = punto.categoria == CategoriaPunto.puntoVerde;
    final esIsla = punto.categoria == CategoriaPunto.islaVerde;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: esPv ? c.primario : (esIsla ? c.tinte : c.superficie),
        borderRadius: BorderRadius.circular(12),
        border: esPv ? null : Border.all(color: esIsla ? c.primario : c.linea, width: esIsla ? 2 : 1.5),
      ),
      child: Icon(
        IconosFill.recycle,
        size: 22,
        color: esPv ? c.sobrePrimario : (esIsla ? c.primarioTexto : c.textoSuave),
      ),
    );
  }
}

/// Abre la app de mapas con la ruta a pie hasta [destino].
Future<void> abrirComoLlegar(BuildContext context, LatLng destino) async {
  final url = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=${destino.latitude},${destino.longitude}&travelmode=walking',
  );
  if (!await launchUrl(url, mode: LaunchMode.externalApplication) && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('No hay una app de mapas para abrir la ruta.')));
  }
}

/// Control segmentado propio, en el estilo de la guía.
class Segmentos<T> extends StatelessWidget {
  const Segmentos({super.key, required this.valor, required this.opciones, required this.cambiar});
  final T valor;
  final Map<T, String> opciones;
  final ValueChanged<T> cambiar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.fondo, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          for (final e in opciones.entries)
            Expanded(
              child: Semantics(
                selected: e.key == valor,
                button: true,
                child: GestureDetector(
                  onTap: () => cambiar(e.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: e.key == valor ? c.superficie : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: e.key == valor
                          ? [BoxShadow(color: c.sombra, blurRadius: 3, offset: const Offset(0, 1))]
                          : null,
                    ),
                    child: Text(
                      e.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: e.key == valor ? c.texto : c.textoSuave,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Vuelve a la pantalla anterior; si se llegó por un enlace directo y no hay
/// historial, va al mapa en vez de fallar.
void volverOIrAlMapa(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/');
  }
}
