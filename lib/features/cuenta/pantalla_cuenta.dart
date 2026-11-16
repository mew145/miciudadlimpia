import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/iconos.dart';
import '../../core/tema/colores.dart';
import '../../estado/sesion.dart';

class PantallaCuenta extends StatelessWidget {
  const PantallaCuenta({super.key, this.volverA});

  /// Ruta a la que se vuelve después de iniciar sesión (por ejemplo /punto-nuevo).
  final String? volverA;

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionEstado>();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(sesion.conSesion ? 'Mi cuenta' : 'Iniciar sesión'),
        actions: [
          IconButton(
            onPressed: () => context.push('/ajustes'),
            tooltip: 'Ajustes',
            icon: const Icon(IconosRegular.gearSix),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: sesion.cargando
              ? const Center(child: CircularProgressIndicator())
              : sesion.conSesion
              ? const _Perfil()
              : _Acceso(volverA: volverA),
        ),
      ),
    );
  }
}

class _Perfil extends StatelessWidget {
  const _Perfil();

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionEstado>();
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final perfil = sesion.perfil;
    Widget opcion(IconData icono, String texto, VoidCallback alTocar) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(icono, color: c.texto),
      title: Text(texto, style: textos.titleSmall),
      trailing: Icon(IconosRegular.caretRight, size: 18, color: c.textoSuave),
      minTileHeight: 56,
      onTap: alTocar,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(perfil?.nombre ?? sesion.usuario?.displayName ?? 'Usuario', style: textos.headlineMedium),
        const SizedBox(height: 4),
        Text(
          [
            sesion.usuario?.email,
            if (perfil != null) perfil.tipo.nombre,
            if (sesion.esAdmin) 'Administrador',
          ].nonNulls.join('\n'),
          style: textos.bodyMedium?.copyWith(color: c.textoSuave),
        ),
        const SizedBox(height: 24),
        opcion(IconosRegular.mapPinPlus, 'Registrar un punto de reciclaje', () => context.push('/punto-nuevo')),
        opcion(IconosRegular.listBullets, 'Mis puntos registrados', () => context.push('/mis-puntos')),
        if (sesion.esAdmin)
          opcion(IconosRegular.shieldCheck, 'Revisar puntos y reportes', () => context.push('/admin')),
        const Divider(height: 32),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () async {
              await sesion.salir();
              if (context.mounted) context.go('/');
            },
            icon: const Icon(IconosRegular.signOut, size: 20),
            label: const Text('Cerrar sesión'),
          ),
        ),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _eliminarCuenta(context),
            style: TextButton.styleFrom(foregroundColor: c.error),
            icon: const Icon(IconosRegular.trash, size: 20),
            label: const Text('Eliminar mi cuenta'),
          ),
        ),
      ],
    );
  }
}

Future<void> _eliminarCuenta(BuildContext context) async {
  final sesion = context.read<SesionEstado>();
  final confirmar = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('¿Eliminar tu cuenta?'),
      content: const Text(
        'Se borran tu cuenta, tu perfil, los puntos que registraste y tus reportes. '
        'Los puntos ya publicados dejarán de verse en el mapa. No se puede deshacer.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: context.colores.error),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Eliminar cuenta'),
        ),
      ],
    ),
  );
  if (confirmar != true || !context.mounted) return;
  final mensajero = ScaffoldMessenger.of(context);
  try {
    await sesion.eliminarCuenta();
    mensajero.showSnackBar(const SnackBar(content: Text('Tu cuenta y tus datos fueron eliminados.')));
    if (context.mounted) context.go('/');
  } on ErrorSesion catch (e) {
    mensajero.showSnackBar(SnackBar(duration: const Duration(seconds: 8), content: Text(e.mensaje)));
  }
}

class _Acceso extends StatefulWidget {
  const _Acceso({this.volverA});
  final String? volverA;

  @override
  State<_Acceso> createState() => _AccesoState();
}

class _AccesoState extends State<_Acceso> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _crear = false;
  bool _ocupado = false;
  bool _verClave = false;
  TipoUsuario _tipo = TipoUsuario.ciudadano;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      await accion();
      if (!mounted) return;
      if (widget.volverA != null) context.go(widget.volverA!);
    } on ErrorSesion catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _enviar() {
    if (!_form.currentState!.validate()) return;
    final sesion = context.read<SesionEstado>();
    _ejecutar(
      () => _crear
          ? sesion.registrar(nombre: _nombre.text, correo: _correo.text, clave: _clave.text, tipo: _tipo)
          : sesion.entrar(_correo.text, _clave.text),
    );
  }

  Future<void> _recuperar() async {
    final correo = _correo.text.trim();
    if (!correo.contains('@')) {
      setState(() => _error = 'Escribe tu correo arriba y vuelve a tocar "Olvidé mi contraseña".');
      return;
    }
    await _ejecutar(() => context.read<SesionEstado>().recuperarClave(correo));
    if (mounted && _error == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Te enviamos un enlace a $correo para crear una contraseña nueva.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            _crear ? 'Con una cuenta puedes registrar puntos de reciclaje y reportar contenedores con problemas.' : 'Inicia sesión para registrar puntos de reciclaje y reportar problemas. Para ver el mapa no hace falta.',
            style: textos.bodyLarge?.copyWith(color: c.textoSuave),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _ocupado ? null : () => _ejecutar(context.read<SesionEstado>().entrarConGoogle),
            icon: const Icon(IconosFill.googleLogo, size: 20),
            label: const Text('Continuar con Google'),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('o con tu correo', style: textos.bodySmall),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 20),
          if (_crear) ...[
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(labelText: 'Nombre o nombre de la institución'),
              validator: (v) => (v ?? '').trim().length < 2 ? 'Escribe tu nombre.' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<TipoUsuario>(
              initialValue: _tipo,
              decoration: const InputDecoration(labelText: 'Te registras como'),
              items: [for (final t in TipoUsuario.values) DropdownMenuItem(value: t, child: Text(t.nombre))],
              onChanged: (v) => setState(() => _tipo = v ?? TipoUsuario.ciudadano),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _correo,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Correo electrónico'),
            validator: (v) => (v ?? '').contains('@') ? null : 'Escribe un correo válido.',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _clave,
            obscureText: !_verClave,
            autofillHints: [_crear ? AutofillHints.newPassword : AutofillHints.password],
            decoration: InputDecoration(
              labelText: 'Contraseña',
              helperText: _crear ? 'Al menos 6 caracteres.' : null,
              suffixIcon: IconButton(
                onPressed: () => setState(() => _verClave = !_verClave),
                tooltip: _verClave ? 'Ocultar contraseña' : 'Mostrar contraseña',
                icon: Icon(_verClave ? IconosRegular.eyeSlash : IconosRegular.eye),
              ),
            ),
            onFieldSubmitted: (_) => _enviar(),
            validator: (v) => (v ?? '').length < 6 ? 'La contraseña debe tener al menos 6 caracteres.' : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: textos.bodyMedium?.copyWith(color: c.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _ocupado ? null : _enviar,
            child: _ocupado
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Text(_crear ? 'Crear cuenta' : 'Iniciar sesión'),
          ),
          const SizedBox(height: 8),
          if (!_crear) TextButton(onPressed: _ocupado ? null : _recuperar, child: const Text('Olvidé mi contraseña')),
          TextButton(
            onPressed: _ocupado
                ? null
                : () => setState(() {
                    _crear = !_crear;
                    _error = null;
                  }),
            child: Text(_crear ? 'Ya tengo una cuenta' : 'Crear una cuenta nueva'),
          ),
        ],
      ),
    );
  }
}
