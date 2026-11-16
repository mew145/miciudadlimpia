import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/config.dart';
import '../data/firestore_conversion.dart';

enum TipoUsuario {
  ciudadano('Ciudadano'),
  institucion('Institución o centro de acopio');

  const TipoUsuario(this.nombre);
  final String nombre;
}

class Perfil {
  const Perfil({required this.nombre, required this.tipo, required this.esAdmin});
  final String nombre;
  final TipoUsuario tipo;
  final bool esAdmin;
}

/// Error de inicio de sesión con un mensaje listo para mostrar.
class ErrorSesion implements Exception {
  const ErrorSesion(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

/// Sesión del usuario (Firebase Authentication) y su perfil en `usuarios/{uid}`.
class SesionEstado extends ChangeNotifier {
  SesionEstado() {
    _sub = _auth.authStateChanges().listen(_alCambiarUsuario);
  }

  final _auth = FirebaseAuth.instance;
  static Future<void>? _googleListo;
  final _db = FirebaseFirestore.instance;
  StreamSubscription<User?>? _sub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subPerfil;

  User? usuario;
  Perfil? perfil;
  bool cargando = true;

  bool get conSesion => usuario != null;
  bool get esAdmin => perfil?.esAdmin ?? false;
  String? get uid => usuario?.uid;

  void _alCambiarUsuario(User? u) {
    usuario = u;
    _subPerfil?.cancel();
    perfil = null;
    if (u == null) {
      cargando = false;
      notifyListeners();
      return;
    }
    _subPerfil = _db
        .doc('usuarios/${u.uid}')
        .snapshots()
        .listen(
          (doc) {
            final d = doc.data();
            perfil = d == null
                ? null
                : Perfil(
                    nombre: d['nombre'] as String? ?? u.displayName ?? 'Usuario',
                    tipo: d['tipo'] == 'institucion' ? TipoUsuario.institucion : TipoUsuario.ciudadano,
                    esAdmin: d['rol'] == 'admin',
                  );
            cargando = false;
            notifyListeners();
          },
          onError: (_) {
            cargando = false;
            notifyListeners();
          },
        );
  }

  Future<void> _crearPerfilSiFalta(User u, {String? nombre, TipoUsuario tipo = TipoUsuario.ciudadano}) async {
    final ref = _db.doc('usuarios/${u.uid}');
    if ((await ref.get()).exists) return;
    await ref.set({
      'nombre': (nombre ?? u.displayName ?? u.email?.split('@').first ?? 'Usuario').trim(),
      'correo': u.email,
      'tipo': tipo.name,
      'rol': 'usuario',
      'creadoEn': FieldValue.serverTimestamp(),
    });
  }

  Future<T> _intentar<T>(Future<T> Function() accion) async {
    try {
      return await accion();
    } on FirebaseAuthException catch (e) {
      throw ErrorSesion(mensajeErrorAuth(e.code));
    } on GoogleSignInException catch (e) {
      throw ErrorSesion(
        e.code == GoogleSignInExceptionCode.canceled ? mensajeErrorAuth('cancelado') : mensajeErrorAuth(e.code.name),
      );
    } on FirebaseException catch (e) {
      throw ErrorSesion(mensajeErrorAuth(e.code));
    }
  }

  Future<void> entrar(String correo, String clave) =>
      _intentar(() => _auth.signInWithEmailAndPassword(email: correo.trim(), password: clave));

  Future<void> registrar({
    required String nombre,
    required String correo,
    required String clave,
    required TipoUsuario tipo,
  }) => _intentar(() async {
    final cred = await _auth.createUserWithEmailAndPassword(email: correo.trim(), password: clave);
    await cred.user!.updateDisplayName(nombre.trim());
    await _crearPerfilSiFalta(cred.user!, nombre: nombre, tipo: tipo);
  });

  Future<void> entrarConGoogle() => _intentar(() async {
    final UserCredential cred;
    if (kIsWeb) {
      cred = await _auth.signInWithPopup(GoogleAuthProvider());
    } else {
      final google = GoogleSignIn.instance;
      _googleListo ??= google.initialize(serverClientId: idClienteWeb);
      await _googleListo;
      final cuenta = await google.authenticate();
      final token = cuenta.authentication.idToken;
      cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: token));
    }
    await _crearPerfilSiFalta(cred.user!);
  });

  Future<void> recuperarClave(String correo) => _intentar(() => _auth.sendPasswordResetEmail(email: correo.trim()));

  Future<void> salir() async {
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  /// Elimina la cuenta y todo lo que el usuario dejó: sus puntos, sus reportes
  /// y su perfil. Firebase exige un inicio de sesión reciente; se comprueba
  /// antes de borrar nada para no dejar la cuenta a medias.
  Future<void> eliminarCuenta() => _intentar(() async {
    final u = _auth.currentUser;
    if (u == null) return;
    final ultimoIngreso = u.metadata.lastSignInTime;
    if (ultimoIngreso == null || DateTime.now().difference(ultimoIngreso) > const Duration(minutes: 4)) {
      throw FirebaseAuthException(code: 'requires-recent-login');
    }
    final puntos = await _db.collection('puntos_reciclaje').where('creadoPor', isEqualTo: u.uid).get();
    final reportes = await _db.collection('reportes').where('creadoPor', isEqualTo: u.uid).get();
    final lote = _db.batch();
    for (final d in [...puntos.docs, ...reportes.docs]) {
      lote.delete(d.reference);
    }
    lote.delete(_db.doc('usuarios/${u.uid}'));
    await lote.commit();
    await u.delete();
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  });

  /// Guarda las preferencias del usuario para llevarlas a otros dispositivos.
  Future<void> guardarPreferencias(Map<String, dynamic> preferencias) async {
    if (uid == null) return;
    await _db.doc('usuarios/$uid').set({'preferencias': preferencias}, SetOptions(merge: true));
  }

  @override
  void dispose() {
    _sub?.cancel();
    _subPerfil?.cancel();
    super.dispose();
  }
}
