---
name: ios-simulador-widgets-y-router
description: Trampas repetibles de Xcode 27, simulador, App Group/WidgetKit, go_router y pruebas con records; con su solución
metadata:
  type: feedback
---

Errores que costaron tiempo en SPEC-326 y cómo evitarlos.

- `pod install` falla con "Unicode Normalization not appropriate for ASCII-8BIT": exportar
  `LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8` antes.
- `flutter build ios --simulator` falla con Flutter 3.41.5 + Xcode 27.2 ("does not contain
  architectures arm64 x86_64"): el `lipo -verify_arch` nuevo solo acepta una arquitectura. No es del
  proyecto. Compilar con `xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -sdk iphonesimulator
  -destination 'generic/platform=iOS Simulator' ARCHS=arm64 ONLY_ACTIVE_ARCH=YES`.
- Para que el simulador respete un App Group hay que firmar ad hoc con entitlements:
  `CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER=
  CODE_SIGNING_ALLOWED=YES CODE_SIGNING_REQUIRED=NO`. Con `CODE_SIGNING_ALLOWED=NO` no hay entitlements.
- Sembrar datos en el App Group del simulador: `defaults write <ruta>` pasa por el cfprefsd del Mac y
  NO escribe el archivo. Escribir el .plist con `plistlib` y reiniciar
  `launchctl kickstart -k system/com.apple.cfprefsd.xpc.daemon` dentro del simulador.
- Un widget con `Timeline(policy: .never)` conserva su línea de tiempo: para verlo con datos nuevos,
  reinstalar la app (extensionChanged) o quitar y volver a poner el widget. Abrir la app sin sesión
  borra el snapshot (es lo correcto).
- Con xcodeproj: el grupo `Flutter` del proyecto no tiene ruta propia; crear el archivo con
  `new_file('Flutter/X.xcconfig')`. La extensión no debe heredar los xcconfig de Pods.
- go_router: si el `redirect` de nivel superior devuelve una ruta, NO se vuelve a evaluar sobre el
  destino. Resolver el destino final dentro del mismo redirect (`computeRedirect`), o una persona sin
  sesión llega a Hoy. Una URL `elena://hoy?...` llega al router como `elena://hoy/?...`.
- En un `AppDelegate` con `FlutterSceneDelegate`, `application(_:open:options:)` no se llama: las URL
  llegan a Flutter. Mejor atenderlas en el router que en Swift.
- Pruebas: un record con un `Map` dentro no se compara por valor en `expect`; convertir a texto antes.
  Un `ProviderScope` reutilizado entre `pumpWidget` ignora overrides nuevos: ponerle `key: UniqueKey()`.
- Un `StateNotifier` que lee un valor inicial async (p. ej. del canal) no debe pisar lo que la persona
  ya eligió mientras tanto (bandera `_touched`).
