import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/iconos.dart';
import '../../core/tema/colores.dart';

/// Dirección que no existe en la app (enlace viejo o mal escrito).
class PantallaNoEncontrada extends StatelessWidget {
  const PantallaNoEncontrada({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(IconosRegular.mapTrifold, size: 48, color: c.textoSuave),
                const SizedBox(height: 16),
                Text('Esta página no existe', style: textos.headlineMedium, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(
                  'Puede que el enlace esté mal escrito o sea de una versión anterior de la app.',
                  style: textos.bodyLarge?.copyWith(color: c.textoSuave),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: () => context.go('/'), child: const Text('Ir al mapa')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
