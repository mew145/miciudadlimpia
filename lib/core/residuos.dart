/// Tipos de residuo que acepta un punto y filtros del mapa.
library;

enum TipoResiduo {
  plastico('Plástico'),
  papel('Papel y cartón'),
  carton('Cartón'),
  vidrio('Vidrio'),
  metal('Latas y metal'),
  electronico('Electrónicos'),
  organico('Orgánico'),
  aceite('Aceite usado'),
  pilas('Pilas'),
  otros('Otros');

  const TipoResiduo(this.nombre);

  final String nombre;

  /// Clave guardada en Firestore (`tiposResiduo`). Desconocida -> otros.
  static TipoResiduo desdeClave(String clave) =>
      TipoResiduo.values.firstWhere((t) => t.name == clave, orElse: () => TipoResiduo.otros);
}

/// Filtros que ofrece el mapa. Papel y cartón van juntos, como en la calle.
enum FiltroResiduo {
  todo('Todo', {}),
  plastico('Plástico', {TipoResiduo.plastico}),
  papelCarton('Papel y cartón', {TipoResiduo.papel, TipoResiduo.carton}),
  vidrio('Vidrio', {TipoResiduo.vidrio}),
  metal('Latas y metal', {TipoResiduo.metal}),
  electronico('Electrónicos', {TipoResiduo.electronico});

  const FiltroResiduo(this.nombre, this.tipos);

  final String nombre;
  final Set<TipoResiduo> tipos;

  bool acepta(Set<TipoResiduo> delPunto) =>
      this == FiltroResiduo.todo || tipos.any(delPunto.contains);

  /// Tipo que representa visualmente al filtro (ícono y color).
  TipoResiduo? get representante => tipos.isEmpty ? null : tipos.first;
}

/// Lista ordenada para mostrar, con papel y cartón unidos en "papel".
List<TipoResiduo> residuosVisibles(Set<TipoResiduo> tipos) {
  final visibles = <TipoResiduo>{};
  for (final t in TipoResiduo.values) {
    if (!tipos.contains(t)) continue;
    visibles.add(t == TipoResiduo.carton ? TipoResiduo.papel : t);
  }
  return visibles.toList();
}
