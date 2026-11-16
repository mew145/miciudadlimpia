import 'package:latlong2/latlong.dart';

import '../core/horario.dart';
import '../core/residuos.dart';

enum CategoriaPunto {
  puntoVerde('punto_verde', 'Punto verde municipal'),
  islaVerde('isla_verde', 'Isla verde'),
  contenedorDiferenciado('contenedor_diferenciado', 'Contenedor diferenciado'),
  centroAcopio('centro_acopio', 'Centro de acopio'),
  otro('otro', 'Punto de reciclaje');

  const CategoriaPunto(this.clave, this.nombre);
  final String clave;
  final String nombre;

  static CategoriaPunto desdeClave(String? clave) =>
      values.firstWhere((c) => c.clave == clave, orElse: () => CategoriaPunto.otro);
}

enum FuentePunto {
  gamlp('Gobierno Autónomo Municipal de La Paz'),
  recyclingspots('Recycling Spots'),
  usuario('Registrado por un usuario');

  const FuentePunto(this.descripcion);
  final String descripcion;
}

enum EstadoPunto { pendiente, aprobado, rechazado }

T _enumPorNombre<T extends Enum>(List<T> valores, Object? nombre, T porDefecto) =>
    valores.firstWhere((v) => v.name == nombre, orElse: () => porDefecto);

class PuntoReciclaje {
  const PuntoReciclaje({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.ubicacion,
    required this.tipos,
    this.direccion,
    this.horario = const [],
    this.horarioTexto,
    this.materialesVerificados = true,
    this.zona,
    this.macrodistrito,
    this.telefono,
    this.fuente = FuentePunto.gamlp,
    this.estado = EstadoPunto.aprobado,
    this.motivoRechazo,
    this.creadoPor,
    this.actualizadoEn,
  });

  final String id;
  final String nombre;
  final CategoriaPunto categoria;
  final LatLng ubicacion;
  final Set<TipoResiduo> tipos;
  final String? direccion;
  final List<FranjaHorario> horario;
  final String? horarioTexto;
  final bool materialesVerificados;
  final String? zona;
  final String? macrodistrito;
  final String? telefono;
  final FuentePunto fuente;
  final EstadoPunto estado;
  final String? motivoRechazo;
  final String? creadoPor;
  final DateTime? actualizadoEn;

  /// Acepta lat/lng sueltos (assets) o `ubicacion` con latitude/longitude
  /// (Firestore GeoPoint convertido por el repositorio).
  factory PuntoReciclaje.desdeMapa(String id, Map<String, dynamic> m) {
    final ubic = m['ubicacion'];
    final lat = (m['lat'] ?? (ubic is Map ? ubic['latitude'] : null)) as num;
    final lng = (m['lng'] ?? (ubic is Map ? ubic['longitude'] : null)) as num;
    final actualizado = m['actualizadoEn'] ?? m['actualizadoOrigen'];
    return PuntoReciclaje(
      id: id,
      nombre: (m['nombre'] as String?)?.trim().isNotEmpty == true
          ? (m['nombre'] as String).trim()
          : 'Punto de reciclaje',
      categoria: CategoriaPunto.desdeClave(m['categoria'] as String?),
      ubicacion: LatLng(lat.toDouble(), lng.toDouble()),
      tipos: ((m['tiposResiduo'] as List?) ?? const []).map((t) => TipoResiduo.desdeClave(t as String)).toSet(),
      direccion: m['direccion'] as String?,
      horario: ((m['horario'] as List?) ?? const [])
          .map((f) => FranjaHorario.desdeMapa(Map<String, dynamic>.from(f as Map)))
          .toList(),
      horarioTexto: m['horarioTexto'] as String?,
      materialesVerificados: m['materialesVerificados'] as bool? ?? true,
      zona: m['zona']?.toString(),
      macrodistrito: m['macrodistrito']?.toString(),
      telefono: m['telefono'] as String?,
      fuente: _enumPorNombre(FuentePunto.values, m['fuente'], FuentePunto.gamlp),
      estado: _enumPorNombre(EstadoPunto.values, m['estado'], EstadoPunto.aprobado),
      motivoRechazo: m['motivoRechazo'] as String?,
      creadoPor: m['creadoPor'] as String?,
      actualizadoEn: actualizado is DateTime ? actualizado : DateTime.tryParse('${actualizado ?? ''}'),
    );
  }

  /// Mapa plano (lat/lng sueltos); el repositorio de Firestore lo convierte
  /// a GeoPoint y agrega las marcas de tiempo del servidor.
  Map<String, dynamic> aMapa() => {
    'nombre': nombre,
    'nombreBusqueda': normalizarBusqueda(nombre),
    'categoria': categoria.clave,
    'lat': ubicacion.latitude,
    'lng': ubicacion.longitude,
    'tiposResiduo': tipos.map((t) => t.name).toList(),
    'direccion': direccion,
    'horario': horario.map((f) => f.aMapa()).toList(),
    'horarioTexto': horarioTexto,
    'materialesVerificados': materialesVerificados,
    'zona': zona,
    'macrodistrito': macrodistrito,
    'telefono': telefono,
    'fuente': fuente.name,
    'estado': estado.name,
    'motivoRechazo': motivoRechazo,
    'creadoPor': creadoPor,
  };
}

class Contenedor {
  const Contenedor({required this.ubicacion, this.capacidad, this.zona, this.macrodistrito});
  final LatLng ubicacion;
  final String? capacidad;
  final String? zona;
  final String? macrodistrito;

  factory Contenedor.desdeMapa(Map<String, dynamic> m) => Contenedor(
    ubicacion: LatLng((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble()),
    capacidad: m['capacidad'] as String?,
    zona: m['zona']?.toString(),
    macrodistrito: m['macrodistrito']?.toString(),
  );
}

enum Turno {
  manana('Mañana'),
  tarde('Tarde'),
  noche('Noche'),
  sinDato('Sin dato');

  const Turno(this.nombre);
  final String nombre;

  static Turno desdeClave(String? clave) => switch (clave) {
    'manana' => Turno.manana,
    'tarde' => Turno.tarde,
    'noche' => Turno.noche,
    _ => Turno.sinDato,
  };
}

/// Tipo de servicio del carro: vaciar contenedores (carga lateral) o recoger
/// las bolsas que se dejan en la acera (carga trasera, puerta a puerta).
enum ServicioRuta {
  contenedores('Vaciado de contenedores'),
  puertaAPuerta('Recojo puerta a puerta');

  const ServicioRuta(this.nombre);
  final String nombre;
}

class Ruta {
  const Ruta({
    required this.servicio,
    required this.turno,
    required this.lineas,
    this.codigo,
    this.nombre,
    this.empresa,
  });

  final String? codigo;
  final String? nombre;
  final String servicio;
  final Turno turno;
  final String? empresa;
  final List<List<LatLng>> lineas;

  factory Ruta.desdeMapa(Map<String, dynamic> m) => Ruta(
    codigo: m['codigo'] as String?,
    nombre: m['nombre'] as String?,
    servicio: m['servicio'] as String? ?? '',
    turno: Turno.desdeClave(m['turno'] as String?),
    empresa: m['empresa'] as String?,
    lineas: ((m['lineas'] as List?) ?? const [])
        .map(
          (l) => (l as List).map((p) => LatLng(((p as List)[0] as num).toDouble(), (p[1] as num).toDouble())).toList(),
        )
        .toList(),
  );

  ServicioRuta get tipoServicio =>
      servicio.toUpperCase().contains('LATERAL') ? ServicioRuta.contenedores : ServicioRuta.puertaAPuerta;

  /// "Sopocachi Bajo, San Jorge y Centro"; sin nombre, el servicio legible.
  String get titulo {
    final n = nombre?.trim();
    if (n == null || n.isEmpty) return servicioLegible;
    final partes = n.split('-').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    // La fuente corta algunos nombres ("LA MER..."): no se adivina el resto.
    final cortado = partes.isNotEmpty && partes.last.endsWith('...');
    if (cortado) partes.removeLast();
    final zonas = partes.map(_tipoTitulo).toList();
    if (cortado) return '${zonas.join(', ')} y otras zonas';
    if (zonas.length == 1) return zonas.single;
    return '${zonas.sublist(0, zonas.length - 1).join(', ')} y ${zonas.last}';
  }

  /// "RECOLECCION CARGA LATERAL NOCTURNA" -> "Recolección con carga lateral, nocturna".
  String get servicioLegible {
    var s = servicio.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
    s = s.replaceAll('recoleccion', 'recolección');
    final m = RegExp(r'^(.*?)carga (lateral|trasera)\s*(.*)$').firstMatch(s);
    if (m != null) {
      final antes = m.group(1)!.trim();
      final resto = m.group(3)!.trim();
      final sufijo = switch (resto) {
        'tarde' => 'de tarde',
        'mañana' => 'de mañana',
        'ladera oeste' => 'Ladera Oeste',
        _ => resto,
      };
      s = '$antes con carga ${m.group(2)}${sufijo.isEmpty ? '' : ', $sufijo'}';
    }
    return s.isEmpty ? 'Recolección de residuos' : s[0].toUpperCase() + s.substring(1);
  }
}

class Zona {
  const Zona({required this.nombre, required this.ubicacion, this.macrodistrito});
  final String nombre;
  final String? macrodistrito;
  final LatLng ubicacion;

  factory Zona.desdeMapa(Map<String, dynamic> m) => Zona(
    nombre: m['zona'] as String,
    macrodistrito: m['macrodistrito'] as String?,
    ubicacion: LatLng((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble()),
  );
}

// En nombres de lugares, El/La/Los van con mayúscula (Villa El Carmen, Los Pinos).
const _minusculas = {'de', 'del', 'y', 'e'};

String _tipoTitulo(String texto) {
  final palabras = texto.toLowerCase().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  return [
    for (final (i, p) in palabras.indexed) i > 0 && _minusculas.contains(p) ? p : p[0].toUpperCase() + p.substring(1),
  ].join(' ');
}

/// Minúsculas, sin tildes y sin espacios extra, para comparar búsquedas.
String normalizarBusqueda(String texto) {
  const conTilde = 'áàäâéèëêíìïîóòöôúùüûñ';
  const sinTilde = 'aaaaeeeeiiiioooouuuun';
  final buffer = StringBuffer();
  for (final c in texto.toLowerCase().trim().split('')) {
    final i = conTilde.indexOf(c);
    buffer.write(i >= 0 ? sinTilde[i] : c);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ');
}
