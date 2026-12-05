#!/bin/sh
# SPEC-330 (R4): en el modo de prueba, el .app del simulador usa un
# GoogleService-Info.plist de demostración (projectId demo-elena) para que iOS
# no configure Firebase con el proyecto real.
#
# La sustitución ocurre SOLO si se cumplen las tres condiciones:
#   1. configuración Debug,
#   2. SDK de simulador,
#   3. USE_EMULATORS=true entre los DART_DEFINES (vienen en base64, separados
#      por comas).
# Sin las tres no se sustituye nada. En Release y Profile el script termina
# sin tocar nada, antes de mirar cualquier archivo.
#
# Xcode vuelve a copiar el plist de producción en cuanto el .app deja de
# coincidir con lo que él copió (se comprobó construyendo primero con la
# bandera y luego sin ella: el .app queda con el plist de producción), así
# que no hace falta restaurar nada.
#
# Variables de Xcode: CONFIGURATION, SDK_NAME, DART_DEFINES, SRCROOT,
# TARGET_BUILD_DIR, WRAPPER_NAME.

[ "${CONFIGURATION}" = "Debug" ] || exit 0

DESTINO="${TARGET_BUILD_DIR}/${WRAPPER_NAME}/GoogleService-Info.plist"
DEMO="${SRCROOT}/Emuladores/GoogleService-Info-demo.plist"

bandera=no
case "${SDK_NAME}" in
  iphonesimulator*)
    old_ifs="$IFS"
    IFS=','
    for d in ${DART_DEFINES}; do
      if [ "$(printf '%s' "$d" | base64 -D 2>/dev/null)" = "USE_EMULATORS=true" ]; then
        bandera=si
      fi
    done
    IFS="$old_ifs"
    ;;
esac

if [ "$bandera" = "si" ]; then
  cp "$DEMO" "$DESTINO" || { echo "error: no se pudo copiar el plist de demostración" >&2; exit 1; }
  echo "SPEC-330: modo de prueba, plist de demostración (demo-elena) en el .app"
  exit 0
fi

exit 0
