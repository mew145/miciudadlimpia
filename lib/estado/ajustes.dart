import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/residuos.dart';
import '../core/tema/colores.dart';

enum EstiloMapa {
  automatico('Según el tema'),
  claro('Claro suave'),
  oscuro('Oscuro'),
  estandar('OpenStreetMap original');

  const EstiloMapa(this.nombre);
  final String nombre;
}

/// Preferencias del usuario. Se guardan en el dispositivo y, con sesión
/// iniciada, también en `usuarios/{uid}.preferencias`.
class Ajustes extends ChangeNotifier {
  Ajustes(this._prefs) {
    _cargar();
  }

  final SharedPreferences _prefs;

  ThemeMode tema = ThemeMode.system;
  Acento acento = Acento.pino;
  double escalaTexto = 1.0;
  bool altoContraste = false;
  bool reducirAnimaciones = false;
  EstiloMapa estiloMapa = EstiloMapa.automatico;
  int radioCercanos = 1000;
  bool capaContenedores = true;
  bool capaRutas = true;
  FiltroResiduo filtroInicial = FiltroResiduo.todo;
  bool hora24 = true;
  bool avisosGenerales = true;
  bool avisosMisPuntos = true;
  bool bienvenidaVista = false;

  static const radios = [300, 500, 1000, 2000];
  static const escalas = [0.9, 1.0, 1.15];

  void _cargar() {
    tema = ThemeMode.values.elementAtOrNull(_prefs.getInt('tema') ?? 0) ?? ThemeMode.system;
    acento = Acento.values.elementAtOrNull(_prefs.getInt('acento') ?? 0) ?? Acento.pino;
    escalaTexto = _prefs.getDouble('escalaTexto') ?? 1.0;
    altoContraste = _prefs.getBool('altoContraste') ?? false;
    reducirAnimaciones = _prefs.getBool('reducirAnimaciones') ?? false;
    estiloMapa = EstiloMapa.values.elementAtOrNull(_prefs.getInt('estiloMapa') ?? 0) ?? EstiloMapa.automatico;
    radioCercanos = _prefs.getInt('radioCercanos') ?? 1000;
    capaContenedores = _prefs.getBool('capaContenedores') ?? true;
    capaRutas = _prefs.getBool('capaRutas') ?? true;
    filtroInicial = FiltroResiduo.values.elementAtOrNull(_prefs.getInt('filtroInicial') ?? 0) ?? FiltroResiduo.todo;
    hora24 = _prefs.getBool('hora24') ?? true;
    avisosGenerales = _prefs.getBool('avisosGenerales') ?? true;
    avisosMisPuntos = _prefs.getBool('avisosMisPuntos') ?? true;
    bienvenidaVista = _prefs.getBool('bienvenidaVista') ?? false;
  }

  void _guardar(void Function() cambio, Future<bool> Function() persistir) {
    cambio();
    persistir();
    notifyListeners();
  }

  set nuevoTema(ThemeMode v) => _guardar(() => tema = v, () => _prefs.setInt('tema', v.index));
  set nuevoAcento(Acento v) => _guardar(() => acento = v, () => _prefs.setInt('acento', v.index));
  set nuevaEscalaTexto(double v) => _guardar(() => escalaTexto = v, () => _prefs.setDouble('escalaTexto', v));
  set nuevoAltoContraste(bool v) => _guardar(() => altoContraste = v, () => _prefs.setBool('altoContraste', v));
  set nuevoReducirAnimaciones(bool v) =>
      _guardar(() => reducirAnimaciones = v, () => _prefs.setBool('reducirAnimaciones', v));
  set nuevoEstiloMapa(EstiloMapa v) => _guardar(() => estiloMapa = v, () => _prefs.setInt('estiloMapa', v.index));
  set nuevoRadioCercanos(int v) => _guardar(() => radioCercanos = v, () => _prefs.setInt('radioCercanos', v));
  set nuevaCapaContenedores(bool v) =>
      _guardar(() => capaContenedores = v, () => _prefs.setBool('capaContenedores', v));
  set nuevaCapaRutas(bool v) => _guardar(() => capaRutas = v, () => _prefs.setBool('capaRutas', v));
  set nuevoFiltroInicial(FiltroResiduo v) =>
      _guardar(() => filtroInicial = v, () => _prefs.setInt('filtroInicial', v.index));
  set nuevaHora24(bool v) => _guardar(() => hora24 = v, () => _prefs.setBool('hora24', v));
  set nuevosAvisosGenerales(bool v) => _guardar(() => avisosGenerales = v, () => _prefs.setBool('avisosGenerales', v));
  set nuevosAvisosMisPuntos(bool v) => _guardar(() => avisosMisPuntos = v, () => _prefs.setBool('avisosMisPuntos', v));
  void marcarBienvenidaVista() => _guardar(() => bienvenidaVista = true, () => _prefs.setBool('bienvenidaVista', true));

  /// Animaciones activas: ni el usuario ni el sistema pidieron reducirlas.
  bool animar(BuildContext context) => !reducirAnimaciones && !MediaQuery.disableAnimationsOf(context);
}
