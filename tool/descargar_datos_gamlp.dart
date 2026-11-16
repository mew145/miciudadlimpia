// Descarga los datos abiertos del GeoServer del GAMLP (SIT) y genera los
// archivos que la app lleva dentro (assets/data) y el archivo semilla para
// cargar los puntos de reciclaje municipales a Firestore.
//
// Uso:  dart run tool/descargar_datos_gamlp.dart
//
// El servidor sitservicios.lapaz.bo envía una cadena de certificados
// incompleta; se acepta solo para ese host.

import 'dart:convert';
import 'dart:io';

import 'gamlp/transformar.dart';

const _host = 'sitservicios.lapaz.bo';
const _wfs = 'https://$_host/geoserver/wfs';

Future<void> main() async {
  final cliente = HttpClient()..badCertificateCallback = (cert, host, port) => host == _host;

  Future<List<Map<String, dynamic>>> capa(String nombre) async {
    final url = Uri.parse(
      '$_wfs?service=WFS&version=1.1.0&request=GetFeature'
      '&typename=$nombre&outputFormat=application/json&srsname=EPSG:4326',
    );
    stdout.writeln('Descargando $nombre ...');
    final req = await cliente.getUrl(url);
    final res = await req.close();
    if (res.statusCode != 200) {
      throw HttpException('$nombre respondió ${res.statusCode}', uri: url);
    }
    final cuerpo = await res.transform(utf8.decoder).join();
    final json = jsonDecode(cuerpo) as Map<String, dynamic>;
    final features = (json['features'] as List).cast<Map<String, dynamic>>();
    stdout.writeln('  ${features.length} registros');
    return features;
  }

  final contenedores = await capa('sit:contenedoresbasura');
  // Rutas con nombre y código (selección) y recorridos completos de La Paz
  // Limpia (sin nombre, cubren más ciudad, incluida la Ladera Oeste).
  final rutas = await capa('sit:rutas_recoleccion_basura_selec');
  final recorridos = await capa('sit:rutas_recoleccion_basura_lpl');
  final puntoVerde = await capa('sit:puntosverdes');
  final islas2021 = await capa('lapaz:siremu_islasverdes012021');
  final zonas = await capa('sit:zonasgu2016');
  cliente.close();

  // Contenedores de basura común (capa del mapa).
  final comunes = <Map<String, dynamic>>[];
  final islas = <Map<String, dynamic>>[];
  final diferenciados = <Map<String, dynamic>>[];
  for (final f in contenedores) {
    final p = f['properties'] as Map<String, dynamic>;
    final c = (f['geometry']?['coordinates'] as List?)?.cast<num>();
    if (c == null || c.length < 2) continue;
    final lat = redondear(c[1]), lng = redondear(c[0]);
    final tipo = p['tipo'] as String?;
    final base = {
      'lat': lat,
      'lng': lng,
      'capacidad': capacidadContenedor(tipo),
      'macrodistrito': p['macro'],
      'distrito': p['distrito'],
      'zona': p['otb'],
    };
    switch (categoriaContenedor(tipo)) {
      case 'isla_verde':
        islas.add(base);
      case 'diferenciado':
        diferenciados.add(base);
      default:
        comunes.add(base);
    }
  }

  // Nombre de cada isla verde: el registro 2021 más cercano (< 80 m).
  final nombres2021 = islas2021.map((f) {
    final c = (f['geometry']['coordinates'] as List).cast<num>();
    final p = f['properties'] as Map<String, dynamic>;
    return (lat: c[1].toDouble(), lng: c[0].toDouble(), nombre: p['ubicacion'] as String?, zona: p['zona'] as String?);
  }).toList();

  final puntos = <Map<String, dynamic>>[];
  for (final f in puntoVerde) {
    final p = f['properties'] as Map<String, dynamic>;
    final c = (f['geometry']['coordinates'] as List).cast<num>();
    puntos.add({
      'idOrigen': f['id'],
      'nombre': 'Punto Verde Central',
      'categoria': 'punto_verde',
      'direccion': p['Direccion'],
      'lat': redondear(c[1]),
      'lng': redondear(c[0]),
      'tiposResiduo': ['plastico', 'papel', 'carton', 'metal', 'vidrio', 'electronico'],
      'materialesVerificados': true,
      'horario': [
        {
          'dias': [1, 2, 3, 4, 5],
          'abre': '08:00',
          'cierra': '12:00',
        },
        {
          'dias': [1, 2, 3, 4, 5],
          'abre': '14:30',
          'cierra': '18:30',
        },
      ],
      'horarioTexto': p['observaciones'],
      'zona': 'Miraflores',
      'macrodistrito': 'Centro',
      'actualizadoOrigen': p['fechaActual'],
    });
  }
  for (final (i, isla) in islas.indexed) {
    final cercana = nombres2021
        .map((n) => (n: n, d: distanciaMetros(isla['lat'], isla['lng'], n.lat, n.lng)))
        .where((x) => x.d < 80)
        .fold<({dynamic n, double d})?>(null, (mejor, x) => mejor == null || x.d < mejor.d ? x : mejor);
    final nombreLugar = cercana?.n.nombre as String?;
    puntos.add({
      'idOrigen': 'isla_verde_$i',
      'nombre': nombreLugar != null ? 'Isla verde $nombreLugar' : 'Isla verde',
      'categoria': 'isla_verde',
      'direccion': nombreLugar,
      'lat': isla['lat'],
      'lng': isla['lng'],
      'tiposResiduo': ['plastico', 'papel', 'carton', 'vidrio', 'metal'],
      'materialesVerificados': false,
      'horario': <Map<String, dynamic>>[],
      'horarioTexto': 'Disponible todo el día',
      'zona': cercana?.n.zona ?? isla['zona'],
      'macrodistrito': isla['macrodistrito'],
      'capacidad': isla['capacidad'],
    });
  }
  for (final (i, d) in diferenciados.indexed) {
    puntos.add({
      'idOrigen': 'diferenciado_$i',
      'nombre': 'Contenedor diferenciado',
      'categoria': 'contenedor_diferenciado',
      'direccion': d['zona'],
      'lat': d['lat'],
      'lng': d['lng'],
      'tiposResiduo': ['plastico', 'papel', 'carton'],
      'materialesVerificados': false,
      'horario': <Map<String, dynamic>>[],
      'horarioTexto': 'Disponible todo el día',
      'zona': d['zona'],
      'macrodistrito': d['macrodistrito'],
      'capacidad': d['capacidad'],
    });
  }

  // Zonas para el buscador: nombre + centroide.
  final listaZonas = zonas.map((f) {
    final p = f['properties'] as Map<String, dynamic>;
    final geom = f['geometry'] as Map<String, dynamic>;
    final anillo = geom['type'] == 'MultiPolygon'
        ? (geom['coordinates'] as List).first.first as List
        : (geom['coordinates'] as List).first as List;
    final c = centroide(anillo.map((v) => (v as List).cast<num>()).toList());
    return {
      'zona': p['zona'],
      'macrodistrito': p['macrodistrito'],
      'distrito': p['distrito'],
      'lat': redondear(c.lat),
      'lng': redondear(c.lng),
    };
  }).toList()..sort((a, b) => (a['zona'] as String).compareTo(b['zona'] as String));

  final fecha = DateTime.now().toUtc().toIso8601String();
  final meta = {'fuente': 'GAMLP – SIT (sitservicios.lapaz.bo)', 'descargado': fecha};

  Future<void> guardar(String ruta, Object datos) async {
    final archivo = File(ruta);
    await archivo.parent.create(recursive: true);
    await archivo.writeAsString(jsonEncode(datos));
    stdout.writeln('Escrito $ruta (${(await archivo.length()) ~/ 1024} KB)');
  }

  await guardar('assets/data/contenedores.json', {...meta, 'contenedores': comunes});
  await guardar('assets/data/rutas.json', {
    ...meta,
    'rutas': [...agruparRutas(rutas), ...agruparRutas(recorridos)],
  });
  await guardar('assets/data/zonas.json', {...meta, 'zonas': listaZonas});
  await guardar('assets/data/puntos_gamlp.json', {...meta, 'puntos': puntos});
  stdout.writeln('Listo: ${comunes.length} contenedores comunes, ${puntos.length} puntos de reciclaje.');
}
