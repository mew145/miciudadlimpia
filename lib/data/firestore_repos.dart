import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import 'consultas.dart';
import 'firestore_conversion.dart';
import 'modelos.dart';
import 'repositorios.dart';

final _db = FirebaseFirestore.instance;
CollectionReference<Map<String, dynamic>> get _puntos => _db.collection('puntos_reciclaje');
CollectionReference<Map<String, dynamic>> get _reportes => _db.collection('reportes');

/// Puntos aprobados desde Firestore en tiempo real, combinados con los
/// municipales incluidos en la app que todavía no se cargaron a la nube.
class PuntosFirestore implements PuntosRepositorio {
  PuntosFirestore(this._bundle);
  final AssetBundle _bundle;

  @override
  Stream<List<PuntoReciclaje>> puntosAprobados() {
    late final StreamController<List<PuntoReciclaje>> salida;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? sub;
    var locales = <PuntoReciclaje>[];
    List<PuntoReciclaje>? nube;
    void emitir() {
      if (!salida.isClosed) salida.add(combinarPuntos(nube ?? const [], locales));
    }

    salida = StreamController(
      onListen: () {
        PuntosDesdeAssets.leer(_bundle).then((l) {
          locales = l;
          emitir();
        });
        sub = _puntos
            .where('estado', isEqualTo: 'aprobado')
            .snapshots()
            .listen(
              (snap) {
                nube = [for (final d in snap.docs) puntoDesdeFirestore(d.id, d.data())];
                emitir();
              },
              onError: (Object e) {
                // Sin conexión: se siguen mostrando los puntos locales.
                if (nube == null && locales.isEmpty) salida.addError(e);
              },
            );
      },
      onCancel: () => sub?.cancel(),
    );
    return salida.stream;
  }

  static Stream<List<PuntoReciclaje>> deUsuario(String uid) => _puntos
      .where('creadoPor', isEqualTo: uid)
      .snapshots()
      .map(
        (s) =>
            [for (final d in s.docs) puntoDesdeFirestore(d.id, d.data())]
              ..sort((a, b) => (b.actualizadoEn ?? DateTime(0)).compareTo(a.actualizadoEn ?? DateTime(0))),
      );

  static Stream<List<PuntoReciclaje>> pendientes() => _puntos
      .where('estado', isEqualTo: 'pendiente')
      .snapshots()
      .map((s) => [for (final d in s.docs) puntoDesdeFirestore(d.id, d.data())]);

  static Future<PuntoReciclaje?> leer(String id) async {
    final d = await _puntos.doc(id).get();
    return d.exists ? puntoDesdeFirestore(d.id, d.data()!) : null;
  }

  /// Crea o actualiza un punto registrado por un usuario: siempre vuelve a revisión.
  static Future<void> guardarDeUsuario(PuntoReciclaje p, {required bool nuevo}) async {
    final datos = puntoAFirestore(p)
      ..['estado'] = 'pendiente'
      ..['fuente'] = 'usuario'
      ..['motivoRechazo'] = null
      ..['actualizadoEn'] = FieldValue.serverTimestamp();
    if (nuevo) {
      datos['creadoEn'] = FieldValue.serverTimestamp();
      await _puntos.add(datos);
    } else {
      // merge: conserva los campos que el formulario no envía, como creadoEn.
      await _puntos.doc(p.id).set(datos, SetOptions(merge: true));
    }
  }

  /// El administrador corrige cualquier punto (también los municipales que aún
  /// solo estaban en la app): se conservan su estado y su fuente.
  static Future<void> guardarComoAdmin(PuntoReciclaje p, String adminUid) {
    final datos = puntoAFirestore(p)
      ..['revisadoPor'] = adminUid
      ..['actualizadoEn'] = FieldValue.serverTimestamp();
    return _puntos.doc(p.id).set(datos, SetOptions(merge: true));
  }

  static Future<void> aprobar(String id, String adminUid) => _puntos.doc(id).update({
    'estado': 'aprobado',
    'motivoRechazo': null,
    'revisadoPor': adminUid,
    'actualizadoEn': FieldValue.serverTimestamp(),
  });

  static Future<void> rechazar(String id, String adminUid, String motivo) => _puntos.doc(id).update({
    'estado': 'rechazado',
    'motivoRechazo': motivo,
    'revisadoPor': adminUid,
    'actualizadoEn': FieldValue.serverTimestamp(),
  });

  static Future<void> eliminar(String id) => _puntos.doc(id).delete();

  /// Carga (o actualiza) los puntos municipales incluidos en la app.
  /// Usa el id de origen, así repetir la carga no duplica puntos.
  static Future<int> importarMunicipales(List<PuntoReciclaje> puntos) async {
    var lote = _db.batch();
    var enLote = 0;
    for (final p in puntos) {
      final datos = puntoAFirestore(p)
        ..['estado'] = 'aprobado'
        ..['fuente'] = 'gamlp'
        ..['actualizadoEn'] = p.actualizadoEn == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(p.actualizadoEn!);
      lote.set(_puntos.doc(p.id), datos, SetOptions(merge: true));
      if (++enLote == 400) {
        await lote.commit();
        lote = _db.batch();
        enLote = 0;
      }
    }
    if (enLote > 0) await lote.commit();
    return puntos.length;
  }
}

enum TipoReporte {
  contenedorLleno('contenedor_lleno', 'Contenedor lleno'),
  contenedorDanado('contenedor_danado', 'Contenedor dañado'),
  puntoCerrado('punto_cerrado', 'El punto está cerrado o ya no existe'),
  otro('otro', 'Otro problema');

  const TipoReporte(this.clave, this.nombre);
  final String clave;
  final String nombre;

  static TipoReporte desdeClave(String? c) => values.firstWhere((t) => t.clave == c, orElse: () => otro);
}

class Reporte {
  const Reporte({
    required this.id,
    required this.tipo,
    required this.descripcion,
    required this.ubicacion,
    required this.abierto,
    this.idPunto,
    this.nombrePunto,
    this.creadoEn,
  });

  final String id;
  final TipoReporte tipo;
  final String descripcion;
  final LatLng ubicacion;
  final bool abierto;
  final String? idPunto;
  final String? nombrePunto;
  final DateTime? creadoEn;
}

class ReportesFirestore {
  static Future<void> crear({
    required String uid,
    required TipoReporte tipo,
    required String descripcion,
    required LatLng ubicacion,
    PuntoReciclaje? punto,
    int? idContenedor,
    String? nombreLugar,
  }) => _reportes.add({
    'tipo': tipo.clave,
    'descripcion': descripcion.trim(),
    'ubicacion': GeoPoint(ubicacion.latitude, ubicacion.longitude),
    'idPunto': punto?.id,
    'nombrePunto': nombreLugar ?? punto?.nombre,
    'idContenedor': idContenedor,
    'estado': 'abierto',
    'creadoPor': uid,
    'creadoEn': FieldValue.serverTimestamp(),
  });

  static Stream<List<Reporte>> abiertos() => _reportes.where('estado', isEqualTo: 'abierto').snapshots().map((s) {
    final lista = [
      for (final d in s.docs)
        Reporte(
          id: d.id,
          tipo: TipoReporte.desdeClave(d['tipo'] as String?),
          descripcion: d.data()['descripcion'] as String? ?? '',
          ubicacion: () {
            final g = d.data()['ubicacion'] as GeoPoint;
            return LatLng(g.latitude, g.longitude);
          }(),
          abierto: true,
          idPunto: d.data()['idPunto'] as String?,
          nombrePunto: d.data()['nombrePunto'] as String?,
          creadoEn: (d.data()['creadoEn'] as Timestamp?)?.toDate(),
        ),
    ];
    return lista..sort((a, b) => (b.creadoEn ?? DateTime(0)).compareTo(a.creadoEn ?? DateTime(0)));
  });

  static Future<void> resolver(String id, String adminUid) => _reportes.doc(id).update({
    'estado': 'resuelto',
    'resueltoPor': adminUid,
    'resueltoEn': FieldValue.serverTimestamp(),
  });
}
