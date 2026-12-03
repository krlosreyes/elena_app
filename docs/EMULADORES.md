# Emuladores locales y cuenta de prueba (SPEC-330)

> **Estado (3-dic-2026): la app todavía NO conecta a los emuladores.** En el simulador iOS,
> `Firebase.initializeApp` ignora el projectId `demo-elena` porque la app ya se configura desde
> `GoogleService-Info.plist` (riesgo R4 de la SPEC). Con la bandera, la app se detiene en una pantalla
> de error y no se conecta a nada (ni a producción). Los emuladores, la siembra y las cuentas sí
> funcionan; falta decidir cómo hacer que la app use `demo-elena` en Debug.

Para usar la app en el simulador **sin tocar producción** (regla 5 de `CLAUDE.md`).
Los emuladores usan el proyecto de demostración `demo-elena`: nunca el real.

## Una sola vez

```bash
cd ~/Proyectos/ElenaApp/elena_app
git checkout fix/apple-1-4-1-fuentes
java -version            # 21 o más; si no: brew install --cask temurin@21
firebase --version       # si no: npm install -g firebase-tools
```

## Cada vez

Terminal 1: emuladores (Ctrl+C los cierra y guarda los datos en `.emuladores/datos/`).

```bash
./scripts/emuladores.sh
./scripts/emuladores.sh --reiniciar   # borra los datos locales y siembra de nuevo
```

Terminal 2: la app en el simulador, con la bandera.

```bash
open -a Simulator
flutter devices                                        # copiar el id del simulador
flutter run -d <id-del-simulador> --dart-define=USE_EMULATORS=true
```

Arriba de todas las pantallas verás la franja ámbar **"Modo de prueba · datos locales"**.
Si no la ves, no estás en modo de prueba.

## Cuentas de prueba

Correo y clave están en `scripts/emuladores/cuenta_prueba.local` (no se versiona; no lo compartas).

```bash
open -e scripts/emuladores/cuenta_prueba.local
```

| Correo | Qué trae |
|---|---|
| `completa@elena.test` | Perfil completo, onboarding terminado, 16:8. Entra directo a Hoy. |
| `nueva@elena.test` | Sin perfil. Entra al onboarding desde el principio. |
| `diabetes@elena.test` | Perfil completo con diabetes con insulina o sulfonilureas, sin supervisión (tope 14:10). Para probar SPEC-325, 327 y 328. |

Los datos son ficticios. El periodo de prueba de 14 días se fija al sembrar; `--reiniciar` lo renueva.
El tour de bienvenida es local del simulador (no vive en Firestore): aparece la primera vez que
entras con cada cuenta en el simulador.

Ver los datos: http://localhost:4000

## Qué no hace

- No emula Cloud Functions: no corren `onUserCreated`, `onUserDeleted` ni `onNudgeCreated`.
- Google, Apple y el enlace mágico no funcionan en modo de prueba; se entra con correo y clave.
- No funciona en iPhone físico (muestra un aviso) ni en Release o Profile.
- El emulador no exige índices compuestos: una consulta puede funcionar aquí y pedir índice en producción.
- Los emuladores usan los puertos 8080, 9099 y 4000. `./scripts/validar.sh --reglas` también usa el 8080:
  cierra los emuladores antes de correrlo.

## Comprobaciones

```bash
node scripts/emuladores/sembrar.selftest.mjs
flutter test test/scripts test/core/config test/core/widgets
./scripts/comprobar_ipa_sin_modo_prueba.sh build/ios/ipa/<archivo>.ipa   # lo corre release_ios.sh
```
