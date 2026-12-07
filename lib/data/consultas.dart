import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import '../core/residuos.dart';
import 'modelos.dart';

class PuntoCercano {
  const PuntoCercano(this.punto, this.distancia);
  final PuntoReciclaje punto;
  final double distancia;
}

class RutaCercana {
  const RutaCercana(this.ruta, this.distancia);
  final Ruta ruta;
  final double distancia;
}

class ContenedorCercano {
  const ContenedorCercano(this.indice, this.contenedor, this.distancia);

  /// Posición en `DatosMunicipales.contenedores`; es el id de /basurero/:id.
  final int indice;
  final Contenedor contenedor;
  final double distancia;
}

/// Los [limite] basureros más cercanos a [origen], el más cercano primero.
List<ContenedorCercano> contenedoresCercanos(List<Contenedor> contenedores, LatLng origen, {int limite = 3}) {
  final todos = [
    for (final (i, c) in contenedores.indexed) ContenedorCercano(i, c, distanciaMetros(origen, c.ubicacion)),
  ]..sort((a, b) => a.distancia.compareTo(b.distancia));
  return todos.take(limite).toList();
}

/// Zona cuyo centro queda más cerca de [p]; null si no hay zonas.
Zona? zonaMasCercana(Iterable<Zona> zonas, LatLng p) {
  Zona? mejor;
  var minima = double.infinity;
  for (final z in zonas) {
    final d = distanciaMetros(p, z.ubicacion);
    if (d < minima) {
      minima = d;
      mejor = z;
    }
  }
  return mejor;
}

/// Puntos que aceptan [filtro] a menos de [radioMetros], el más cercano primero.
List<PuntoCercano> puntosCercanos(
  Iterable<PuntoReciclaje> puntos,
  LatLng origen, {
  required double radioMetros,
  required FiltroResiduo filtro,
}) {
  return [
    for (final p in puntos)
      if (filtro.acepta(p.tipos)) PuntoCercano(p, distanciaMetros(origen, p.ubicacion)),
  ].where((c) => c.distancia <= radioMetros).toList()..sort((a, b) => a.distancia.compareTo(b.distancia));
}

/// Rutas con algún tramo a menos de [radioMetros], la más cercana primero.
List<RutaCercana> rutasCercanas(Iterable<Ruta> rutas, LatLng origen, {required double radioMetros}) {
  final resultado = <RutaCercana>[];
  for (final r in rutas) {
    var minima = double.infinity;
    for (final linea in r.lineas) {
      final d = distanciaALineaMetros(origen, linea);
      if (d < minima) minima = d;
    }
    if (minima <= radioMetros) resultado.add(RutaCercana(r, minima));
  }
  return resultado..sort((a, b) => a.distancia.compareTo(b.distancia));
}

enum TipoResultado { zona, punto }

class ResultadoBusqueda {
  const ResultadoBusqueda(this.tipo, this.titulo, this.subtitulo, this.ubicacion, {this.punto});
  final TipoResultado tipo;
  final String titulo;
  final String subtitulo;
  final LatLng ubicacion;
  final PuntoReciclaje? punto;
}

/// Busca zonas y puntos por nombre. Primero los que empiezan con el texto.
List<ResultadoBusqueda> buscar(String texto, Iterable<Zona> zonas, Iterable<PuntoReciclaje> puntos, {int limite = 8}) {
  final q = normalizarBusqueda(texto);
  if (q.length < 2) return const [];
  final empiezan = <ResultadoBusqueda>[];
  final contienen = <ResultadoBusqueda>[];
  void agregar(String nombre, ResultadoBusqueda r) {
    final n = normalizarBusqueda(nombre);
    if (n.startsWith(q)) {
      empiezan.add(r);
    } else if (n.contains(q)) {
      contienen.add(r);
    }
  }

  for (final z in zonas) {
    agregar(
      z.nombre,
      ResultadoBusqueda(
        TipoResultado.zona,
        z.nombre,
        'Zona${z.macrodistrito == null ? '' : ', macrodistrito ${_titulo(z.macrodistrito!)}'}',
        z.ubicacion,
      ),
    );
  }
  for (final p in puntos) {
    agregar(p.nombre, ResultadoBusqueda(TipoResultado.punto, p.nombre, p.categoria.nombre, p.ubicacion, punto: p));
  }
  return [...empiezan, ...contienen].take(limite).toList();
}

String _titulo(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

/// Rutas cuyo turno y tipo de servicio están entre los elegidos.
List<Ruta> filtrarRutas(Iterable<Ruta> rutas, {required Set<Turno> turnos, required Set<ServicioRuta> servicios}) =>
    rutas.where((r) => turnos.contains(r.turno) && servicios.contains(r.tipoServicio)).toList();

/// Puntos de la nube más los locales (municipales incluidos en la app) que aún
/// no se cargaron a Firestore. Si un punto está en ambos, gana la nube.
List<PuntoReciclaje> combinarPuntos(List<PuntoReciclaje> nube, List<PuntoReciclaje> locales) {
  final ids = {for (final p in nube) p.id};
  return [...nube, ...locales.where((p) => !ids.contains(p.id))];
}
