import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../comun/componentes.dart';
import '../guia/pantalla_guia.dart';
import '../mapa/panel_cercanos.dart';

enum _Seccion { donde, que }

/// Pestaña Reciclaje: dónde reciclar (puntos cercanos por material) y qué
/// reciclar (la guía). Es un complemento de lo principal: basura y recolección.
class PantallaReciclaje extends StatefulWidget {
  const PantallaReciclaje({super.key});

  @override
  State<PantallaReciclaje> createState() => _PantallaReciclajeState();
}

class _PantallaReciclajeState extends State<PantallaReciclaje> {
  final _scroll = ScrollController();
  var _seccion = _Seccion.donde;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Reciclaje')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Segmentos<_Seccion>(
                  valor: _seccion,
                  opciones: const {_Seccion.donde: 'Dónde reciclar', _Seccion.que: 'Qué reciclar'},
                  cambiar: (v) => setState(() => _seccion = v),
                ),
              ),
              Expanded(
                child: switch (_seccion) {
                  _Seccion.donde => PanelCercanos(scroll: _scroll, alElegir: (p) => context.push('/punto/${p.id}')),
                  _Seccion.que => const ContenidoGuia(),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
