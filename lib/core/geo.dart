import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

const _radioTierra = 6371000.0;

/// Distancia en metros entre dos puntos (Haversine).
double distanciaMetros(LatLng a, LatLng b) {
  final dLat = _rad(b.latitude - a.latitude);
  final dLng = _rad(b.longitude - a.longitude);
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(_rad(a.latitude)) * math.cos(_rad(b.latitude)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * _radioTierra * math.asin(math.sqrt(h));
}

/// Distancia en metros desde [p] al tramo más cercano de [linea].
///
/// Proyecta a un plano local centrado en [p] (equirectangular); el error es
/// despreciable para las distancias cortas que usa la app (< 5 km).
double distanciaALineaMetros(LatLng p, List<LatLng> linea) {
  if (linea.isEmpty) return double.infinity;
  if (linea.length == 1) return distanciaMetros(p, linea.first);
  final cosLat = math.cos(_rad(p.latitude));
  (double, double) plano(LatLng q) => (
        _rad(q.longitude - p.longitude) * cosLat * _radioTierra,
        _rad(q.latitude - p.latitude) * _radioTierra,
      );
  var minima = double.infinity;
  var (ax, ay) = plano(linea.first);
  for (var i = 1; i < linea.length; i++) {
    final (bx, by) = plano(linea[i]);
    final dx = bx - ax, dy = by - ay;
    final largo2 = dx * dx + dy * dy;
    final t = largo2 == 0 ? 0.0 : (((-ax) * dx + (-ay) * dy) / largo2).clamp(0.0, 1.0);
    final cx = ax + t * dx, cy = ay + t * dy;
    minima = math.min(minima, math.sqrt(cx * cx + cy * cy));
    ax = bx;
    ay = by;
  }
  return minima;
}

/// "450 m" bajo 1 km (redondeado a 10 m); "1,7 km" o "12 km" desde 1 km.
String formatoDistancia(double metros) {
  if (metros < 1000) {
    final m = (metros / 10).round() * 10;
    return '${m >= 1000 ? 990 : m} m';
  }
  final km = metros / 1000;
  if (km >= 10) return '${km.round()} km';
  final texto = km.toStringAsFixed(1).replaceAll('.', ',');
  return '${texto.endsWith(',0') ? texto.substring(0, texto.length - 2) : texto} km';
}

double _rad(double grados) => grados * math.pi / 180;
