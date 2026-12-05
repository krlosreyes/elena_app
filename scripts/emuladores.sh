#!/usr/bin/env bash
# SPEC-330: emuladores locales de Firebase (Auth y Firestore) con datos
# persistentes y cuentas de prueba sembradas. Todo con el projectId de
# demostración `demo-elena`: nunca toca el proyecto real.
#
# Uso:
#   ./scripts/emuladores.sh              arranca (importa los datos guardados)
#   ./scripts/emuladores.sh --reiniciar  borra los datos locales y siembra de nuevo
#
# Ctrl+C cierra los emuladores y guarda los datos en .emuladores/datos/.
# La app se corre aparte:  flutter run -d <simulador> --dart-define=USE_EMULATORS=true
# Correo y clave de las cuentas: scripts/emuladores/cuenta_prueba.local

set -euo pipefail
cd "$(dirname "$0")/.."

PROYECTO="demo-elena"
DATOS=".emuladores/datos"
CUENTA="scripts/emuladores/cuenta_prueba.local"

REINICIAR=0
case "${1:-}" in
  "") ;;
  --reiniciar) REINICIAR=1 ;;
  *) echo "Opción desconocida: $1  (usa --reiniciar o nada)"; exit 2 ;;
esac

falla() { echo "ERROR: $*" >&2; exit 1; }

# ── Requisitos (mismo criterio que validar.sh --reglas) ──────────────────
java_mayor() { java -version 2>&1 | head -1 | grep -oE '"[0-9]+' | tr -d '"'; }

if ! command -v java >/dev/null 2>&1 || [ "$(java_mayor)" -lt 21 ] 2>/dev/null; then
  # macOS: si hay un JDK 21 instalado, se usa solo para este script.
  if [ -x /usr/libexec/java_home ] && J21=$(/usr/libexec/java_home -v 21 2>/dev/null); then
    export JAVA_HOME="$J21"
    export PATH="$JAVA_HOME/bin:$PATH"
  fi
fi
command -v java >/dev/null 2>&1 || falla "falta Java 21 o más.  brew install --cask temurin@21"
MAYOR=$(java_mayor)
case "$MAYOR" in
  ''|*[!0-9]*) falla "no se pudo leer la versión de Java." ;;
esac
[ "$MAYOR" -ge 21 ] || falla "firebase-tools exige Java 21 o más (tienes $MAYOR).  brew install --cask temurin@21
Si ya lo instalaste:  export JAVA_HOME=\$(/usr/libexec/java_home -v 21)"
command -v firebase >/dev/null 2>&1 || falla "falta el CLI de Firebase.  npm install -g firebase-tools"
command -v node >/dev/null 2>&1 || falla "falta Node 18 o más (la siembra usa fetch)."
[ "$(node -p 'process.versions.node.split(".")[0]')" -ge 18 ] || falla "Node 18 o más."

# ── Puertos libres (antes de arrancar nada) ──────────────────────────────
for puerto in 8080 9099 4000; do
  if lsof -nP -iTCP:"$puerto" -sTCP:LISTEN >/dev/null 2>&1; then
    if [ "$puerto" = "8080" ]; then
      falla "el puerto 8080 (Firestore) está ocupado. Puede ser ./scripts/validar.sh --reglas o una sesión anterior de este script. Ciérralo y vuelve a correr."
    fi
    falla "el puerto $puerto está ocupado. Cierra lo que lo usa (¿una sesión anterior de este script?) y vuelve a correr."
  fi
done

# ── Datos locales ────────────────────────────────────────────────────────
if [ "$REINICIAR" = 1 ]; then
  echo "Borrando los datos locales (.emuladores/) y la clave de prueba…"
  rm -rf .emuladores
  rm -f "$CUENTA"
fi
mkdir -p "$DATOS"

IMPORTAR=()
if [ -f "$DATOS/firebase-export-metadata.json" ]; then
  IMPORTAR=(--import "$DATOS")
fi

# ── Emuladores ───────────────────────────────────────────────────────────
echo "Arrancando Auth (9099) y Firestore (8080) con el proyecto $PROYECTO…"
firebase emulators:start --project "$PROYECTO" --only auth,firestore \
  "${IMPORTAR[@]+"${IMPORTAR[@]}"}" --export-on-exit "$DATOS" &
PID=$!

cerrar() {
  echo
  echo "Cerrando emuladores y guardando los datos en $DATOS …"
  kill -INT "$PID" 2>/dev/null || true
  wait "$PID" 2>/dev/null || true
  exit 0
}
trap cerrar INT TERM

# Esperar a que respondan (hasta ~90 s).
LISTO=0
for _ in $(seq 1 90); do
  if curl -s -o /dev/null http://localhost:4400/emulators \
     && curl -s -o /dev/null http://localhost:9099/ \
     && curl -s -o /dev/null http://localhost:8080/; then
    LISTO=1; break
  fi
  kill -0 "$PID" 2>/dev/null || falla "los emuladores se cerraron al arrancar. Revisa firebase-debug.log."
  sleep 1
done
[ "$LISTO" = 1 ] || { kill -INT "$PID" 2>/dev/null || true; falla "los emuladores no respondieron en 90 s."; }

# ── Siembra (idempotente) ────────────────────────────────────────────────
node scripts/emuladores/sembrar.mjs || { kill -INT "$PID" 2>/dev/null || true; wait "$PID" 2>/dev/null || true; falla "la siembra falló y pudo quedar a medias (una cuenta creada sin sus datos no se completa sola). Vuelve a correr con:  ./scripts/emuladores.sh --reiniciar"; }

echo
echo "Listo."
echo "  Interfaz de los emuladores: http://localhost:4000"
echo "  Correo y clave de prueba:   $CUENTA   (no lo compartas)"
echo "  Ctrl+C para cerrar y guardar los datos."
wait "$PID" || true
