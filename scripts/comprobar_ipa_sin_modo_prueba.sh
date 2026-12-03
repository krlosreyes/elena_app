#!/usr/bin/env bash
# SPEC-330 (CA-14): el build de Release no debe llevar rastros del modo de
# prueba (emuladores locales). Busca las cadenas del modo en el binario de
# Dart del .ipa (o de un Runner.app) y falla si encuentra alguna.
#
# Uso: ./scripts/comprobar_ipa_sin_modo_prueba.sh <archivo.ipa | Runner.app>
set -euo pipefail

OBJETIVO="${1:-}"
[ -n "$OBJETIVO" ] || { echo "Uso: $0 <archivo.ipa | Runner.app>" >&2; exit 2; }

BIN_REL="Frameworks/App.framework/App"
TMP=""
trap '[ -z "$TMP" ] || rm -rf "$TMP"' EXIT

case "$OBJETIVO" in
  *.ipa)
    [ -f "$OBJETIVO" ] || { echo "No existe $OBJETIVO" >&2; exit 2; }
    TMP=$(mktemp -d)
    unzip -q -o "$OBJETIVO" "Payload/Runner.app/$BIN_REL" -d "$TMP"
    BIN="$TMP/Payload/Runner.app/$BIN_REL"
    ;;
  *.app)
    BIN="$OBJETIVO/$BIN_REL"
    ;;
  *) echo "Se esperaba un .ipa o un .app: $OBJETIVO" >&2; exit 2 ;;
esac
[ -f "$BIN" ] || { echo "No se encontró $BIN" >&2; exit 2; }

if strings -a "$BIN" | grep -nE 'demo-elena|Modo de prueba|9099'; then
  echo "El build de Release contiene el modo de prueba. No se sube." >&2
  exit 1
fi
echo "OK: el binario de Release no contiene el modo de prueba."
