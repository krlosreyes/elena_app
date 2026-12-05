#!/usr/bin/env bash
# SPEC-330 (CA-14): el build de Release no debe llevar rastros del modo de
# prueba (emuladores locales). Busca las cadenas del modo en el binario de
# Dart del .ipa (o de un Runner.app) y falla si encuentra alguna. También
# falla si el GoogleService-Info.plist del .app es el de demostración
# (projectId demo-elena; ver ios/Emuladores/ y la ampliación R4 de la SPEC).
#
# Uso: ./scripts/comprobar_ipa_sin_modo_prueba.sh <archivo.ipa | Aplicacion.app>
set -euo pipefail

OBJETIVO="${1:-}"
[ -n "$OBJETIVO" ] || { echo "Uso: $0 <archivo.ipa | Aplicacion.app>" >&2; exit 2; }

BIN_REL="Frameworks/App.framework/App"
PLIST_REL="GoogleService-Info.plist"
TMP=""
trap '[ -z "$TMP" ] || rm -rf "$TMP"' EXIT

case "$OBJETIVO" in
  *.ipa)
    [ -f "$OBJETIVO" ] || { echo "No existe $OBJETIVO" >&2; exit 2; }
    TMP=$(mktemp -d)
    # El .app se llama ElenaApp.app (no Runner.app): se busca dentro de Payload.
    unzip -q -o "$OBJETIVO" "Payload/*.app/$BIN_REL" "Payload/*.app/$PLIST_REL" -d "$TMP"
    BIN=$(find "$TMP/Payload" -path "*/$BIN_REL" -type f | head -1)
    PLIST=$(find "$TMP/Payload" -maxdepth 2 -name "$PLIST_REL" -type f | head -1)
    ;;
  *.app)
    BIN="$OBJETIVO/$BIN_REL"
    PLIST="$OBJETIVO/$PLIST_REL"
    ;;
  *) echo "Se esperaba un .ipa o un .app: $OBJETIVO" >&2; exit 2 ;;
esac
[ -n "${BIN:-}" ] && [ -f "$BIN" ] || { echo "No se encontró el binario de Dart (App.framework/App) en $OBJETIVO" >&2; exit 2; }

[ -n "${PLIST:-}" ] && [ -f "$PLIST" ] || { echo "No se encontró $PLIST_REL en $OBJETIVO" >&2; exit 2; }

# El plist puede ser XML o binario: se lee el valor con plutil y, además, se
# busca el texto por si plutil no lo entiende.
PROJECT_ID=$(plutil -extract PROJECT_ID raw -o - "$PLIST" 2>/dev/null || true)
if [ "$PROJECT_ID" = "demo-elena" ] || grep -aq 'demo-elena' "$PLIST"; then
  echo "El GoogleService-Info.plist del .app es el de demostración (demo-elena)." >&2
  echo "El build de Release contiene el modo de prueba. No se sube." >&2
  exit 1
fi

if strings -a "$BIN" | grep -nE 'demo-elena|Modo de prueba|9099'; then
  echo "El build de Release contiene el modo de prueba. No se sube." >&2
  exit 1
fi
echo "OK: el binario de Release no contiene el modo de prueba (ni el plist de demostración)."
