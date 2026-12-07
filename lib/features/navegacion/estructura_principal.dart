import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/iconos.dart';
import '../../core/tema/colores.dart';
import '../../estado/mapa_estado.dart';
import '../mapa/pantalla_mapa.dart' show LogoApp;

class _Destino {
  const _Destino(this.etiqueta, this.icono, this.iconoActivo);
  final String etiqueta;
  final IconData icono;
  final IconData iconoActivo;
}

const _destinos = [
  _Destino('Mapa', IconosRegular.mapTrifold, IconosFill.mapTrifold),
  _Destino('Recolección', IconosRegular.truck, IconosFill.truck),
  _Destino('Reciclaje', IconosRegular.recycle, IconosFill.recycle),
  _Destino('Cuenta', IconosRegular.userCircle, IconosFill.userCircle),
];

/// Navegación fija: barra inferior en teléfonos y barra lateral de íconos en
/// pantallas anchas. Siempre visible, nunca tapa el contenido.
class EstructuraPrincipal extends StatelessWidget {
  const EstructuraPrincipal({super.key, required this.navegacion});
  final StatefulNavigationShell navegacion;

  void _ir(BuildContext context, int indice) {
    // Al salir de Recolección, el mapa vuelve a mostrar todas las rutas por igual.
    if (navegacion.currentIndex == 1 && indice != 1) context.read<MapaEstado>().resaltarRuta(null);
    navegacion.goBranch(indice, initialLocation: indice == navegacion.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final ancho = MediaQuery.sizeOf(context).width >= 900;

    if (ancho) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: c.fondo,
              selectedIndex: navegacion.currentIndex,
              onDestinationSelected: (i) => _ir(context, i),
              labelType: NavigationRailLabelType.all,
              indicatorColor: c.tinte,
              leading: const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: LogoApp(tamano: 40)),
              selectedLabelTextStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.primarioTexto),
              unselectedLabelTextStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textoSuave),
              destinations: [
                for (final d in _destinos)
                  NavigationRailDestination(
                    icon: Icon(d.icono, color: c.textoSuave),
                    selectedIcon: Icon(d.iconoActivo, color: c.primarioTexto),
                    label: Text(d.etiqueta),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: c.linea),
            Expanded(child: navegacion),
          ],
        ),
      );
    }

    return Scaffold(
      body: navegacion,
      bottomNavigationBar: NavigationBar(
        backgroundColor: c.superficie,
        indicatorColor: c.tinte,
        height: 68,
        selectedIndex: navegacion.currentIndex,
        onDestinationSelected: (i) => _ir(context, i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final d in _destinos)
            NavigationDestination(
              icon: Icon(d.icono, color: c.textoSuave),
              selectedIcon: Icon(d.iconoActivo, color: c.primarioTexto),
              label: d.etiqueta,
            ),
        ],
      ),
    );
  }
}
