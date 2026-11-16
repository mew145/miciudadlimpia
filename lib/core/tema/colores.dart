import 'package:flutter/material.dart';

import '../iconos.dart';

import '../../data/modelos.dart';
import '../residuos.dart';

/// Colores de la app según la guía de estilo (docs/guia_estilo.md).
@immutable
class ColoresApp extends ThemeExtension<ColoresApp> {
  const ColoresApp({
    required this.fondo,
    required this.superficie,
    required this.texto,
    required this.textoSuave,
    required this.linea,
    required this.primario,
    required this.sobrePrimario,
    required this.primarioTexto,
    required this.tinte,
    required this.pizarra,
    required this.sobrePizarra,
    required this.abierto,
    required this.aviso,
    required this.error,
    required this.sombra,
    required this.turnoManana,
    required this.turnoTarde,
    required this.turnoNoche,
    required this.oscuro,
  });

  final Color fondo, superficie, texto, textoSuave, linea;
  final Color primario, sobrePrimario, primarioTexto, tinte;
  final Color pizarra, sobrePizarra, abierto, aviso, error, sombra;
  final Color turnoManana, turnoTarde, turnoNoche;
  final bool oscuro;

  static const ubicacion = Color(0xFF2F6DB5);

  Color colorTurno(Turno t) => switch (t) {
    Turno.manana => turnoManana,
    Turno.tarde => turnoTarde,
    Turno.noche => turnoNoche,
    Turno.sinDato => pizarra,
  };

  factory ColoresApp.crear({required bool oscuro, required Acento acento, bool altoContraste = false}) {
    if (oscuro) {
      return ColoresApp(
        fondo: const Color(0xFF0F1512),
        superficie: const Color(0xFF1A2420),
        texto: const Color(0xFFE7EDE9),
        textoSuave: altoContraste ? const Color(0xFFE7EDE9) : const Color(0xFFA9B6AF),
        linea: altoContraste ? const Color(0xFF8A9A92) : const Color(0xFF33413B),
        primario: acento.oscuro,
        sobrePrimario: const Color(0xFF0F1512),
        primarioTexto: acento.oscuro,
        tinte: acento.tinteOscuro,
        pizarra: const Color(0xFF9DB0BF),
        sobrePizarra: const Color(0xFF0F1512),
        abierto: const Color(0xFF7FCFA6),
        aviso: const Color(0xFFE6AE52),
        error: const Color(0xFFF28B82),
        sombra: const Color(0x80000000),
        turnoManana: const Color(0xFFE6AE52),
        turnoTarde: const Color(0xFFF08A5D),
        turnoNoche: const Color(0xFF97A5F0),
        oscuro: true,
      );
    }
    return ColoresApp(
      fondo: const Color(0xFFF3F5F3),
      superficie: const Color(0xFFFFFFFF),
      texto: const Color(0xFF18211D),
      textoSuave: altoContraste ? const Color(0xFF18211D) : const Color(0xFF4E5A54),
      linea: altoContraste ? const Color(0xFF4E5A54) : const Color(0xFFD6DDD8),
      primario: acento.claro,
      sobrePrimario: const Color(0xFFFFFFFF),
      primarioTexto: acento.claro,
      tinte: acento.tinteClaro,
      pizarra: const Color(0xFF4B5D6B),
      sobrePizarra: const Color(0xFFFFFFFF),
      abierto: const Color(0xFF1D7A4F),
      aviso: const Color(0xFF8A5A00),
      error: const Color(0xFFB3261E),
      sombra: const Color(0x29142C22),
      turnoManana: const Color(0xFFB7791F),
      turnoTarde: const Color(0xFFC4532B),
      turnoNoche: const Color(0xFF3F4FA8),
      oscuro: false,
    );
  }

  @override
  ColoresApp copyWith() => this;

  @override
  ColoresApp lerp(ColoresApp? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return ColoresApp(
      fondo: l(fondo, other.fondo),
      superficie: l(superficie, other.superficie),
      texto: l(texto, other.texto),
      textoSuave: l(textoSuave, other.textoSuave),
      linea: l(linea, other.linea),
      primario: l(primario, other.primario),
      sobrePrimario: l(sobrePrimario, other.sobrePrimario),
      primarioTexto: l(primarioTexto, other.primarioTexto),
      tinte: l(tinte, other.tinte),
      pizarra: l(pizarra, other.pizarra),
      sobrePizarra: l(sobrePizarra, other.sobrePizarra),
      abierto: l(abierto, other.abierto),
      aviso: l(aviso, other.aviso),
      error: l(error, other.error),
      sombra: l(sombra, other.sombra),
      turnoManana: l(turnoManana, other.turnoManana),
      turnoTarde: l(turnoTarde, other.turnoTarde),
      turnoNoche: l(turnoNoche, other.turnoNoche),
      oscuro: t < 0.5 ? oscuro : other.oscuro,
    );
  }
}

/// Un color por cada ruta con nombre (como la leyenda del mapa municipal).
/// Tonos medios que se distinguen entre sí sobre el mapa claro y el oscuro.
const paletaRutas = <Color>[
  Color(0xFFD62828),
  Color(0xFF2A9D8F),
  Color(0xFF3A5BA9),
  Color(0xFFE07A1F),
  Color(0xFF8E44AD),
  Color(0xFF1B9AAA),
  Color(0xFFC2185B),
  Color(0xFF6A994E),
  Color(0xFFB8860B),
  Color(0xFF5E60CE),
  Color(0xFFD35400),
  Color(0xFF00897B),
  Color(0xFFAD1457),
  Color(0xFF7CB342),
  Color(0xFF3949AB),
  Color(0xFFE76F51),
  Color(0xFF6D4C41),
  Color(0xFF0097A7),
  Color(0xFF9C27B0),
  Color(0xFF455A64),
];

/// Colores de acento que el usuario puede elegir en Ajustes.
enum Acento {
  pino('Pino', 'el color predeterminado', Color(0xFF1D5A43), Color(0xFF7FCFA6), Color(0xFFE6F0EA), Color(0xFF1F3229)),
  lago('Lago', 'azul del Titicaca', Color(0xFF1D5878), Color(0xFF7CC0E3), Color(0xFFE4EEF4), Color(0xFF1A2D38)),
  tierra('Tierra', 'tono de adobe', Color(0xFF7A4A22), Color(0xFFE2AE7E), Color(0xFFF4ECE4), Color(0xFF33271D)),
  grafito('Grafito', 'sobrio y neutro', Color(0xFF33414C), Color(0xFFB5C3CF), Color(0xFFE9EDF0), Color(0xFF252D33));

  const Acento(this.nombre, this.descripcion, this.claro, this.oscuro, this.tinteClaro, this.tinteOscuro);
  final String nombre, descripcion;
  final Color claro, oscuro, tinteClaro, tinteOscuro;
}

/// Ícono y colores de cada residuo: el mismo en filtros, marcadores y guía.
class VisualResiduo {
  const VisualResiduo(this.color, this.tinta, this.icono);
  final Color color;
  final Color tinta;
  final IconData icono;

  static VisualResiduo de(TipoResiduo t) => switch (t) {
    TipoResiduo.plastico => const VisualResiduo(Color(0xFFD9A400), Color(0xFF3B2F00), IconosFill.beerBottle),
    TipoResiduo.papel ||
    TipoResiduo.carton => const VisualResiduo(Color(0xFF2F6DB5), Colors.white, IconosFill.newspaper),
    TipoResiduo.vidrio => const VisualResiduo(Color(0xFF2E8B57), Colors.white, IconosFill.wine),
    TipoResiduo.metal => const VisualResiduo(Color(0xFF6B7680), Colors.white, IconosFill.cylinder),
    TipoResiduo.electronico => const VisualResiduo(Color(0xFFB23A3A), Colors.white, IconosFill.deviceMobile),
    TipoResiduo.organico => const VisualResiduo(Color(0xFF8A5A2B), Colors.white, IconosFill.carrot),
    TipoResiduo.aceite => const VisualResiduo(Color(0xFF9A7B12), Colors.white, IconosFill.drop),
    TipoResiduo.pilas => const VisualResiduo(Color(0xFF5B4B8A), Colors.white, IconosFill.batteryFull),
    TipoResiduo.otros => const VisualResiduo(Color(0xFF6B7680), Colors.white, IconosFill.dotsThreeCircle),
  };
}

extension ColoresContexto on BuildContext {
  ColoresApp get colores => Theme.of(this).extension<ColoresApp>()!;
}
