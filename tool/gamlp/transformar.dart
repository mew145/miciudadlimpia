// Funciones puras que convierten las capas WFS del GAMLP al formato
// compacto que usa la app. Separadas del script para poder probarlas.

import 'dart:math' as math;

/// Redondea a 5 decimales (~1 m), suficiente para el mapa y reduce el peso.
double redondear(num valor) => (valor * 100000).round() / 100000;

/// Distancia en metros entre dos coordenadas (fórmula de Haversine).
double distanciaMetros(double lat1, double lng1, double lat2, double lng2) {
  const radioTierra = 6371000.0;
  final dLat = _rad(lat2 - lat1);
  final dLng = _rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * radioTierra * math.asin(math.sqrt(a));
}

double _rad(double grados) => grados * math.pi / 180;

/// Centroide de un anillo de polígono [[lng, lat], ...] ponderado por área.
/// Si el área es casi cero, devuelve el promedio de los vértices.
({double lat, double lng}) centroide(List<List<num>> anillo) {
  double area = 0, cx = 0, cy = 0;
  for (var i = 0; i < anillo.length - 1; i++) {
    final x0 = anillo[i][0].toDouble(), y0 = anillo[i][1].toDouble();
    final x1 = anillo[i + 1][0].toDouble(), y1 = anillo[i + 1][1].toDouble();
    final cruz = x0 * y1 - x1 * y0;
    area += cruz;
    cx += (x0 + x1) * cruz;
    cy += (y0 + y1) * cruz;
  }
  if (area.abs() < 1e-12) {
    final n = anillo.length;
    final lng = anillo.fold<double>(0, (s, p) => s + p[0]) / n;
    final lat = anillo.fold<double>(0, (s, p) => s + p[1]) / n;
    return (lat: lat, lng: lng);
  }
  area /= 2;
  return (lat: cy / (6 * area), lng: cx / (6 * area));
}

/// Clasifica el texto "tipo" de la capa de contenedores.
/// Devuelve 'isla_verde', 'diferenciado' o 'comun'.
String categoriaContenedor(String? tipo) {
  final t = (tipo ?? '').toLowerCase();
  if (t.contains('isla')) return 'isla_verde';
  if (t.contains('diferenciado')) return 'diferenciado';
  return 'comun';
}

/// "contenedores domiciliarios 3_2m3" -> "3,2 m³"; null si no hay capacidad.
String? capacidadContenedor(String? tipo) {
  final m = RegExp(r'(\d+)[_.,]?(\d*)\s*m3').firstMatch(tipo ?? '');
  if (m == null) return null;
  final entero = m.group(1)!;
  final decimal = m.group(2)!;
  return decimal.isEmpty ? '$entero m³' : '$entero,$decimal m³';
}

/// "MAÑANA" -> "manana", "TARDE" -> "tarde", "NOCHE" -> "noche".
String normalizarTurno(String? turno) {
  final t = (turno ?? '').toUpperCase();
  if (t.startsWith('MA')) return 'manana';
  if (t.startsWith('TA')) return 'tarde';
  if (t.startsWith('NO')) return 'noche';
  return 'sin_dato';
}

/// Simplificación Douglas-Peucker sobre puntos [lat, lng].
/// [tolerancia] en grados (0.00004 ≈ 4 m en La Paz).
List<List<double>> simplificar(List<List<double>> puntos, double tolerancia) {
  if (puntos.length < 3) return puntos;
  var maxDist = 0.0;
  var indice = 0;
  final a = puntos.first, b = puntos.last;
  for (var i = 1; i < puntos.length - 1; i++) {
    final d = _distanciaASegmento(puntos[i], a, b);
    if (d > maxDist) {
      maxDist = d;
      indice = i;
    }
  }
  if (maxDist <= tolerancia) return [a, b];
  final izquierda = simplificar(puntos.sublist(0, indice + 1), tolerancia);
  final derecha = simplificar(puntos.sublist(indice), tolerancia);
  return [...izquierda.sublist(0, izquierda.length - 1), ...derecha];
}

double _distanciaASegmento(List<double> p, List<double> a, List<double> b) {
  final dx = b[0] - a[0], dy = b[1] - a[1];
  final largo2 = dx * dx + dy * dy;
  var t = largo2 == 0 ? 0.0 : ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / largo2;
  t = t.clamp(0.0, 1.0);
  final x = a[0] + t * dx - p[0], y = a[1] + t * dy - p[1];
  return math.sqrt(x * x + y * y);
}

/// Agrupa tramos de ruta (features MultiLineString). Con código ('codi')
/// agrupa por código; sin código (capa LPL) agrupa por servicio y turno.
/// Cada tramo trae coordenadas [lng, lat, z]; se guardan como [lat, lng].
List<Map<String, dynamic>> agruparRutas(List<Map<String, dynamic>> features) {
  final porClave = <String, Map<String, dynamic>>{};
  for (final f in features) {
    final p = f['properties'] as Map<String, dynamic>;
    final codigo = (p['codi'] as String?)?.trim();
    final clave = codigo ?? '${p['descripcio']}|${p['turno']}';
    final nombre = p['ruta'] as String?;
    final ruta = porClave.putIfAbsent(clave, () => {
          'codigo': codigo,
          'nombre': nombre == null ? null : _limpiarEspacios(nombre),
          'servicio': _limpiarEspacios(p['descripcio'] as String? ?? ''),
          'turno': normalizarTurno(p['turno'] as String?),
          'empresa': _limpiarEspacios(p['empresa'] as String? ?? ''),
          'lineas': <List<List<double>>>[],
        });
    final geom = f['geometry'] as Map<String, dynamic>?;
    if (geom == null) continue;
    final lineas = geom['type'] == 'MultiLineString'
        ? geom['coordinates'] as List
        : [geom['coordinates'] as List];
    for (final linea in lineas) {
      final puntos = simplificar(
        (linea as List)
            .map((c) => [redondear((c as List)[1] as num), redondear(c[0] as num)])
            .toList(),
        0.00004,
      );
      if (puntos.length >= 2) (ruta['lineas'] as List).add(puntos);
    }
  }
  return porClave.values.toList();
}

String _limpiarEspacios(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');
