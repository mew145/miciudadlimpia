#!/usr/bin/env bash
# Regenera lib/core/iconos.dart con los íconos de Phosphor que usa el código
# (IconosRegular.x / IconosFill.x). Toma los códigos del paquete
# phosphor_flutter 2.1.0 en la caché de pub, solo como fuente de datos.
#
# Uso (Git Bash, desde la raíz del proyecto):  bash tool/generar_iconos.sh
set -euo pipefail

CACHE="${PUB_CACHE:-$LOCALAPPDATA/Pub/Cache}/hosted/pub.dev/phosphor_flutter-2.1.0/lib/src"
if [ ! -d "$CACHE" ]; then
  echo "Falta $CACHE. Ejecuta: dart pub cache add phosphor_flutter --version 2.1.0" >&2
  exit 1
fi

salida=lib/core/iconos.dart
faltan=0
{
  echo "// Íconos de Phosphor Icons (MIT, ver assets/fonts/Phosphor-LICENSE.txt)."
  echo "// Se usan las fuentes directamente porque phosphor_flutter 2.1.0 no compila"
  echo "// con Flutter 3.47 (IconData ahora es una clase final)."
  echo "// Archivo generado por tool/generar_iconos.sh: no editar a mano."
  echo "import 'package:flutter/widgets.dart';"
  echo
  for estilo in Regular Fill; do
    archivo=$(echo "$estilo" | tr 'A-Z' 'a-z')
    echo "abstract final class Iconos$estilo {"
    for n in $(grep -rhoE "Iconos$estilo\.[a-zA-Z0-9]+" lib --include=*.dart | grep -v "^$salida" | sed "s/Iconos$estilo\.//" | sort -u); do
      cod=$(grep -oE "static const $n = PhosphorFlatIconData\(0x[0-9a-f]+" "$CACHE/phosphor_icons_$archivo.dart" | grep -oE "0x[0-9a-f]+" || true)
      if [ -z "$cod" ]; then
        echo "Ícono no encontrado: Iconos$estilo.$n" >&2
        faltan=1
        continue
      fi
      echo "  static const $n = IconData($cod, fontFamily: 'Phosphor$estilo');"
    done
    echo "}"
    echo
  done
} > "$salida.tmp"
mv "$salida.tmp" "$salida"
echo "$(grep -c 'static const' "$salida") íconos en $salida"
exit $faltan
