import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'modelos.dart';

/// Datos oficiales que viajan dentro de la app (assets/data), generados por
/// tool/descargar_datos_gamlp.dart. No consumen lecturas de Firestore.
class DatosMunicipales {
  const DatosMunicipales({
    required this.contenedores,
    required this.rutas,
    required this.zonas,
    required this.fechaDescarga,
  });

  final List<Contenedor> contenedores;
  final List<Ruta> rutas;
  final List<Zona> zonas;
  final DateTime? fechaDescarga;

  static Future<DatosMunicipales> cargar(AssetBundle bundle) async {
    final textos = await Future.wait([
      bundle.loadString('assets/data/contenedores.json'),
      bundle.loadString('assets/data/rutas.json'),
      bundle.loadString('assets/data/zonas.json'),
    ]);
    return compute(_parsear, textos);
  }

  static DatosMunicipales _parsear(List<String> textos) {
    final c = jsonDecode(textos[0]) as Map<String, dynamic>;
    final r = jsonDecode(textos[1]) as Map<String, dynamic>;
    final z = jsonDecode(textos[2]) as Map<String, dynamic>;
    return DatosMunicipales(
      contenedores: (c['contenedores'] as List).map((e) => Contenedor.desdeMapa(e as Map<String, dynamic>)).toList(),
      rutas: (r['rutas'] as List).map((e) => Ruta.desdeMapa(e as Map<String, dynamic>)).toList(),
      zonas: (z['zonas'] as List).map((e) => Zona.desdeMapa(e as Map<String, dynamic>)).toList(),
      fechaDescarga: DateTime.tryParse(c['descargado'] as String? ?? ''),
    );
  }
}

/// Origen de los puntos de reciclaje. Firestore en producción; los datos
/// municipales incluidos sirven de respaldo sin conexión.
abstract class PuntosRepositorio {
  /// Puntos aprobados, actualizados en tiempo real cuando la fuente lo permite.
  Stream<List<PuntoReciclaje>> puntosAprobados();
}

class PuntosDesdeAssets implements PuntosRepositorio {
  PuntosDesdeAssets(this._bundle);
  final AssetBundle _bundle;

  static Future<List<PuntoReciclaje>> leer(AssetBundle bundle) async {
    final texto = await bundle.loadString('assets/data/puntos_gamlp.json');
    final json = jsonDecode(texto) as Map<String, dynamic>;
    return (json['puntos'] as List).map((e) {
      final m = e as Map<String, dynamic>;
      return PuntoReciclaje.desdeMapa(m['idOrigen'] as String, m);
    }).toList();
  }

  @override
  Stream<List<PuntoReciclaje>> puntosAprobados() => Stream.fromFuture(leer(_bundle));
}
