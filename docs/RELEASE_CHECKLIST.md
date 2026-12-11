# Puerta de calidad para builds de App Store

Ningún build se compila para App Store sin pasar esta lista completa (regla de `CLAUDE.md`).
Se copia la sección "Registro del build" al final de este archivo, se llena y se hace commit
junto con el bump del build. Si un punto no se puede cumplir, el build no sale: Carlos decide
si se corrige antes o si se aprueba una excepción escrita en el registro.

## 0. Datos del build

- Versión y build que se va a compilar (`pubspec.yaml` + 1, lo sube `release_ios.sh`).
- Último build **enviado** a App Store Connect (revisión o tienda) y su commit.
- Rango auditado: `git log --oneline <commit del último build enviado>..HEAD`.
- SPECs incluidas en el rango (todas aprobadas por Carlos).

## 1. Verde automático (en la rama que se compila, árbol limpio)

```bash
git status --short                                   # vacío
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos                     # sin errores ni avisos nuevos
flutter test                                         # todo en verde
```

## 2. Todas las pantallas abren sin error

- La prueba de SPEC-316 recorre todas las rutas del router con perfil vacío y con perfil
  completo, y falla si alguna lanza excepción. Debe pasar en verde.
- Si se agregó o quitó una ruta en el rango, la prueba y la lista de la sección 5 se
  actualizan en el mismo cambio.
- Desde el build 93, sin SPEC-316 implementada y en verde no se compila ningún build. No hay
  más excepciones a este punto (la del 1.0.1+92 fue única y sin precedente; ver el registro).

## 3. Auditoría del diff completo

- `qa-auditor` sobre **todo** el diff desde el último build enviado (sección 0), no solo
  sobre el último commit. Veredicto APROBADO, sin bloqueantes.
- `ciencia-coherencia` si el rango toca un cálculo o un texto de salud (regla 3 de
  `CLAUDE.md` y definición del agente). Veredicto COHERENTE.
- Las lecciones de cada auditoría quedan en `.claude/agent-memory/<agente>/MEMORY.md`.

## 4. Compilar

```bash
./scripts/validar.sh --reglas      # verde sobre el commit actual
./scripts/release_ios.sh           # sube el build en 1, compila el .ipa y hace commit del bump
```

`release_ios.sh` también corre `./scripts/comprobar_ipa_sin_modo_prueba.sh` sobre el .ipa
(SPEC-330, CA-14): si el binario trae `demo-elena`, `Modo de prueba` o `9099`, o si el
`GoogleService-Info.plist` del `.app` es el de demostración (`demo-elena`), aborta
antes de commitear el bump. Anota el resultado ("OK: el binario de Release no contiene el
modo de prueba.") en el registro del build.

Subir el .ipa a App Store Connect y esperar a que TestFlight lo procese.

## 5. Recorrido manual de Carlos en TestFlight

En un iPhone real, con el build de TestFlight, con una cuenta de prueba (nunca datos reales
de usuarios). Abrir cada pantalla, comprobar que se ve completa, que se puede volver y que
no aparece una pantalla gris o de error. Hacer el recorrido dos veces: con una cuenta recién
creada (sin historial) y con una cuenta con datos. Probar además una vez con el tamaño de
texto más grande del sistema.

Lista generada desde `lib/src/router/app_router.dart`. Las rutas que solo redirigen
(`/open`, `/open/imr`, `/open/welcome`, `/estadisticas`, `/analysis/reloj`) no son pantallas.
`/retos` y `/retos/:code` están ocultas (`kRetosEnabled = false`) y deben redirigir a Análisis.

### Antes de iniciar sesión
- [ ] `/splash` — inicio de la app
- [ ] `/login` — Iniciar sesión
- [ ] `/register` — Crear cuenta (desde Login)
- [ ] `/forgot-password` — Olvidé mi contraseña (desde Login)
- [ ] `/set-password` — Crear contraseña (enlace del correo)
- [ ] `/onboarding` — registro completo, hasta el final, con cuenta nueva

### Hoy
- [ ] `/dashboard` — Hoy (sin ayuno, con ayuno en curso y con ventana de comida)
- [ ] `/reloj` — Reloj circadiano (tarjeta del reloj en Hoy)
- [ ] `/nutrition/minuta` — Minuta (tarjeta de comidas en Hoy)
- [ ] `/nutrition/intake` — Registro de comida (desde la minuta)
- [ ] `/aprende` — Aprende con Elena
- [ ] `/sleep-routine` — Rutina nocturna (toque en el aviso de la noche)

### Análisis y progreso
- [ ] `/analysis` — Análisis (barra inferior)
- [ ] `/analysis/pillar/imr`
- [ ] `/analysis/pillar/weight`
- [ ] `/analysis/pillar/bodyFatPct`
- [ ] `/analysis/pillar/fastingHours`
- [ ] `/analysis/pillar/nutritionAPct`
- [ ] `/analysis/pillar/hydrationLiters`
- [ ] `/analysis/pillar/exerciseMin`
- [ ] `/analysis/pillar/sleepHours`
- [ ] `/analysis/daily-score` — Score del día
- [ ] `/analysis/resultados` — Tus resultados
- [ ] `/analysis/habitos` — Tus hábitos
- [ ] `/analysis/racha` — Tu racha (también desde el score de Hoy)
- [ ] `/analysis/glucosa` — Tu glucosa (solo si el protocolo de glucosa está activo)
- [ ] `/progress` — Progreso
- [ ] `/goals/setup` — Objetivos (desde Perfil)

### Perfil
- [ ] `/profile` — Perfil (barra inferior)
- [ ] `/profile/cuenta` — Cuenta y datos personales
- [ ] `/profile/notificaciones` — Avisos (activar y desactivar uno)
- [ ] `/profile/salud` — Salud y Apple Salud
- [ ] `/profile/fuentes` — Fuentes científicas
- [ ] `/profile/ayuda` — Ayuda
- [ ] `/profile/biometricos` — Datos biométricos
- [ ] `/profile/body-composition` — Composición corporal
- [ ] `/profile/badges` — Insignias
- [ ] `/profile/ritmos` — Ritmos
- [ ] `/profile/protocolo` — Protocolo de ayuno
- [ ] `/profile/objetivos` — Objetivos
- [ ] `/profile/ejercicio` — Hábitos de ejercicio
- [ ] `/profile/widget-guia` — Pon a Elena en tu pantalla (solo iOS 16 o posterior; se abre desde la fila de Perfil › Ajustes)
- [ ] `/profile/disclaimer` — Aviso de salud
- [ ] `/legal/privacy` — Política de privacidad
- [ ] `/legal/terms` — Términos de uso

### Avisos
- [ ] Tocar un aviso de cada tipo activo abre la pantalla correcta.

### Widget del iPhone (SPEC-326)

Solo en builds que incluyen la extensión `ElenaWidget`. Necesita un iPhone real con iOS 16 o
posterior (CA-2, CA-3, CA-5, CA-14, CA-19 y la parte real de CA-20 no se pueden aceptar en el
simulador) y una cuenta de prueba.

**Antes de compilar (una sola vez, en developer.apple.com o en Xcode con el equipo de Carlos):**
- [ ] App Group `group.com.metamorfosis.elena` registrado.
- [ ] Identificador `com.metamorfosis.elena.elenaApp.ElenaWidget` registrado, con el App Group.
- [ ] El identificador de la app (`com.metamorfosis.elena.elenaApp`) con el App Group activado.
- [ ] Perfiles de firma regenerados. Xcode > Signing & Capabilities en Runner y en ElenaWidget
      muestran el App Group sin errores. `./scripts/release_ios.sh` firma también la extensión.
- [x] Textos marcados [REVISAR] confirmados por Carlos: descripción del ajuste y "Tu privacidad" (aprobados tal cual por Carlos el 3-dic-2026).
- [ ] Capturas reales del iPhone en español para los 8 pasos de la guía (hoy son esquemas con
      ícono).

**Pruebas automáticas del widget (además de `flutter test`):**
```bash
cd ios && xcodebuild test -project Runner.xcodeproj -scheme ElenaWidgetTests \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

**Recorrido manual:**
- [ ] CA-20: poner un widget (cualquiera de los cuatro) y volver a la app: la fila "Pon a Elena en tu
      pantalla" desaparece a más tardar al abrir Perfil. Quitar todos y volver: la fila vuelve.
- [ ] CA-2: iniciar un ayuno, cerrar la app a la fuerza y esperar 2 h: el tiempo del widget difiere
      menos de 1 min de la hora real.
- [ ] CA-3: al llegar a la meta, el widget pasa a "Ayuno: meta cumplida" sin abrir la app (iOS puede
      tardar hasta 5 min).
- [ ] CA-4: terminar el ayuno: el widget muestra "Ventana abierta" y "Hasta las {hora}" en menos de
      5 s después de volver a la pantalla de inicio.
- [ ] CA-5 y CA-9: a la hora del aviso "Cierra tu día" el widget pasa a "Tu día sigue abierto" y las
      metas pasan a "Toca para registrar tu día" (también con el aviso apagado).
- [ ] CA-12: registrar agua, ejercicio, comida o sueño, o cambiar una meta en "Mis objetivos": el
      widget cambia en menos de 5 s después de volver a la pantalla de inicio.
- [ ] CA-14: con el ajuste en su valor inicial, bloquear el teléfono: los cuatro widgets muestran sus
      datos en la pantalla de bloqueo y en StandBy. Activar "Ocultar mis datos en la pantalla de
      bloqueo": bloqueado, muestran "Desbloquea para ver tu día"; con Face ID, vuelven los datos.
      Desactivarlo: los datos se ven de nuevo bloqueado.
- [ ] CA-15 y CA-16: cerrar sesión: el widget pasa a "Abre Elena para empezar" y el ajuste de
      ocultar se conserva. Entrar con otra cuenta de prueba: nunca aparecen datos de la anterior.
- [ ] CA-11: tocar cada widget con la app cerrada, en segundo plano y en otra pantalla: abre Hoy.
      Sin sesión, abre el ingreso.
- [ ] Modo oscuro, tintado (iOS 18 o posterior) y texto más grande del sistema: el estado y
      "X de N" se ven completos.
- [ ] CA-19 y CA-26: recorrer la guía en un iPhone en español con la versión de iOS vigente y la
      anterior; "Tu privacidad" se ve completa.
- [ ] CA-21: en un iPhone o simulador con iOS 15: sin widget, sin fila y sin ajuste.
- [ ] CA-25: ingresar con Google sigue funcionando.
- [ ] CA-24: la Live Activity sigue sin activarse (ningún archivo nativo registra
      `elena/live_activity`).

**Widget mediano de la pantalla de inicio (ampliación V3, 7-dic-2026):**
- [ ] CA-V3-8: poner solo un mediano: la fila "Pon a Elena en tu pantalla" de Perfil desaparece;
      quitarlo: vuelve.
- [ ] CA-V3-9: tocar el mediano con la app cerrada y con la app abierta en otra pantalla: abre Hoy.
- [ ] CA-V3-3: poner el mediano y el pequeño a la vez: mismos datos (estado, tiempo, "X de 4" y
      pilares cumplidos).
- [ ] CA-V3-7: con "Ocultar mis datos en la pantalla de bloqueo" activado, bloquear y deslizar a la
      vista Hoy: el mediano muestra solo el logo, "Elena" y "Desbloquea para ver tu día" (sin
      cronómetro, barra, conteo, círculos ni nombres de pilar).
- [ ] CA-V3-5 y CA-V3-10: modo claro, oscuro y tintado; texto grande del sistema (sin texto montado
      ni cortado, "X de 4" siempre visible); VoiceOver lee el estado, "Metas de hoy, X de 4" y cada
      pilar ("Sueño, cumplida").

**Avance por pilar (ampliación V4, 10-dic-2026), con el pequeño y el mediano puestos:**
- [ ] CA-V4-6: sumar 250 ml de agua, volver al inicio: el anillo y la cifra cambian en menos de 5 s.
      Lo mismo con ejercicio, una comida y sueño.
- [ ] CA-V4-10: con una cuenta de prueba sin Apple Health (o con el permiso de Salud negado), después
      de la hora de despertar del perfil: el mediano muestra "… est. de … h" con el arco discontinuo y
      suave y sin ✓, y el pequeño el anillo suave. Tocar "Sí, desperté" en la app: al volver al inicio,
      cifra sin "est.", arco normal y ✓ si cumple la meta.
- [ ] CA-V4-13 y CA-V4-17: el mediano no muestra nombres de pilar con ningún tamaño de texto; VoiceOver
      los lee ("Agua, 1,25 de 2,5 litros, pendiente").
- [ ] CA-V4-4: llegar a la meta de agua: anillo lleno con ✓ en los dos tamaños y ✓ en Hoy. Descontar el
      vaso: se quita el ✓ en el widget y en Hoy.
- [ ] Cambiar la meta de ejercicio en "Mis objetivos": la cifra muestra la meta nueva.
- [ ] CA-V4-9: activar "Ocultar", bloquear, deslizar a la vista Hoy y poner el teléfono en StandBy: sin
      anillos ni cifras.
- [ ] CA-V4-11 y CA-V4-12: claro, oscuro, tintado y texto grande: cifras de 15 pt o más sin cortar;
      cumplido (relleno con ✓), pendiente (arco continuo) y estimado (arco discontinuo) se distinguen
      por la forma.
- [ ] CA-V4-15: cerrar sesión y entrar con la cuenta de prueba: ninguna cifra de la cuenta anterior.

## 6. Crashlytics

- Después del recorrido, en Crashlytics, filtrar por la versión y el build nuevos.
- Cero errores fatales nuevos. Cualquier fatal nuevo bloquea el envío.
- Los no fatales nuevos se revisan; si alguno indica una pantalla rota, bloquea el envío.

## 7. Enviar

Solo con los puntos 0 a 6 cumplidos (o con excepciones escritas de Carlos), Carlos envía el
build a revisión en App Store Connect.

---

## Registro del build (copiar y llenar por cada build)

```
Build: X.Y.Z+N   Fecha:   Rama/commit:
Último build enviado: X.Y.Z+M (commit ...)   Rango: ...
SPECs: ...
1. format / analyze / test:          ☐
2. Prueba de todas las pantallas:    ☐  (excepción: ...)
3. qa-auditor (veredicto, fecha):    ☐
   ciencia-coherencia (si aplica):   ☐
4. validar.sh / release_ios.sh:      ☐
5. Recorrido en TestFlight (Carlos): ☐  cuenta nueva ☐  cuenta con datos ☐  texto grande ☐
6. Crashlytics sin fatales nuevos:   ☐
Excepciones aprobadas por Carlos: ...
```

### 1.0.1+92 (hotfix SPEC-314, Perfil › Avisos)

```
Build: 1.0.1+92   Fecha: 28-nov-2026   Rama/commit: fix/apple-1-4-1-fuentes (commit del bump lo crea release_ios.sh)
Último build enviado: 1.0.1+90 (498651e, en revisión)   Rango: 498651e..HEAD
  Código: solo SPEC-314 (c187d96, 07623e7). 537674a y su revert b51b080 se anulan.
  Resto: bump a 91 (664200e, build descartado), documentos y memoria de agentes.
Build hoy en la App Store: ___ (lo completa Carlos). El fallo de Avisos está en todos los builds desde 1.0.0+76.
SPECs: SPEC-314 (aprobada 28-nov).
1. format / analyze / test:          ☑ (2487 pruebas, 26 issues previos, 0 nuevos)
2. Prueba de todas las pantallas:    ☐ EXCEPCIÓN (ver abajo)
3. qa-auditor (veredicto, fecha):    ☑ APROBADO 28-nov sobre 914b8c7..07623e7
   ciencia-coherencia (si aplica):   no aplica (sin cálculos ni textos de salud)
4. validar.sh / release_ios.sh:      ☑ validar.sh VERDE completo sobre 189b717 (2487 pruebas y 69/69 reglas de Firestore,
                                       primera vez que corren; requiere Java 21 en el PATH). release_ios.sh: bump e9c28bc,
                                       build/ios/ipa/elena_app.ipa 28-nov 20:31. El script hizo `git push` de la rama
                                       (664200e..e9c28bc) como parte de su paso 7.
5. Recorrido en TestFlight (Carlos): ☐  cuenta nueva ☐  cuenta con datos ☐  texto grande ☐
   Primero: Perfil › Avisos abre, activar/desactivar un aviso, botón atrás (CA-10).
6. Crashlytics sin fatales nuevos:   ☐
Excepciones aprobadas por Carlos (28-nov-2026):
  Punto 2, única y sin precedente: 1.0.1+92 se compila sin SPEC-316. Lo cubren la prueba de la
  pantalla Avisos (notification_settings_screen_test.dart) y el recorrido manual completo de
  Carlos de las 46 pantallas en TestFlight. Desde el build 93, sin SPEC-316 no se compila nada.
P1 (SPEC-314): gesto de volver confirmado con prueba de widget (iOS + go_router) sobre el código
  del 91, no en simulador; en el 92 vuelve el botón atrás.
```

### 1.0.1+93 (SPEC-316, 318, 321, 322) — SOLO TESTFLIGHT, NO SE ENVÍA

```
Build: 1.0.1+93   Fecha: 30-nov-2026   Rama/commit: fix/apple-1-4-1-fuentes, bump 9373649 (código en e355c2e)
Último build enviado: 1.0.1+90 (498651e, en revisión)   Rango: 498651e..9373649
SPECs: SPEC-314 (ya en el 92), SPEC-316, SPEC-318, SPEC-321, SPEC-322.
1. format / analyze / test:          ☑ 0 cambios, 26 issues previos (0 nuevos), 3021 pruebas
2. Prueba de todas las pantallas:    ☑ 267/267, kExcepciones vacía (Carlos, 30-nov). CA-14 sin red: confirmar.
3. qa-auditor (veredicto, fecha):    ☑ 29-nov sobre a0b7ea4..e02660d: 316 y 322 con observaciones, 321 aprobada.
                                       e355c2e (precarga de fuentes, solo test/) sin auditoría propia.
   ciencia-coherencia (si aplica):   ☒ BLOQUEANTE 30-nov: aviso de 16 h (ID 203, notification_scheduler.dart:397)
                                       "limpieza profunda" sin respaldo en humanos; corrección en SPEC-323 → build 94.
4. validar.sh / release_ios.sh:      ☑ validar.sh --reglas VERDE sobre e355c2e (3021 pruebas, 69/69 reglas, Java 21).
                                       release_ios.sh: bump 9373649, build/ios/ipa/elena_app.ipa 30-nov 10:26.
5. Recorrido en TestFlight (Carlos): ☐  cuenta nueva ☐  cuenta con datos ☐  texto grande ☐
   Incluye: avisos sin límite (activar los 8, apagarlos, volver a fábrica), Perfil › Avisos sin "Máx.", Objetivos y onboarding "Tus objetivos".
6. Crashlytics sin fatales nuevos:   ☐
Decisión: el 93 se sube a TestFlight para el recorrido y NO se envía a revisión. Se envía el 94 con SPEC-323.
Pendiente: dominio del texto legal de la app (metamorfosisreal.com parece aparcado; Carlos eligió metamorfosisvital.com.co, 30-nov).
```

### 1.0.1+94 (SPEC-323, SPEC-324) — el que se envía a revisión

```
Build: 1.0.1+94   Fecha: 2-dic-2026   Rama/commit: fix/apple-1-4-1-fuentes (bump lo crea release_ios.sh)
Último build enviado: 1.0.1+90 (498651e, en revisión)   Rango: 498651e..HEAD
SPECs: SPEC-314, 316, 318, 321, 322 (ya en el 93) + SPEC-323, SPEC-324 (aprobadas 1-dic).
1. format / analyze / test:          ☑ 0 cambios, 26 issues previos (0 nuevos), 3050 pruebas
2. Prueba de todas las pantallas:    ☑ en verde dentro de la corrida completa
3. qa-auditor (veredicto, fecha):    ☑ APROBADO CON OBSERVACIONES 2-dic sobre 498651e..5567066 (sin bloqueantes)
   ciencia-coherencia (si aplica):   ☑ COHERENTE 2-dic sobre aec9349 (aviso 203). Levanta el bloqueante del 93.
4. validar.sh / release_ios.sh:      ☑ release_ios.sh: bump 32d2ef0, build/ios/ipa/elena_app.ipa 2-dic 08:33, push hecho. Subido con Transporter.
5. Recorrido en TestFlight (Carlos): ☐  cuenta nueva ☐  cuenta con datos ☐  texto grande ☐
   Incluye: aviso de 16 h contraído con texto grande, ¿se corta "Si sientes mareo o temblor…"? (P3 de SPEC-323)
   y Perfil › Política de privacidad y Términos con el correo y dominio nuevos.
6. Crashlytics sin fatales nuevos:   ☐
Manual de Carlos antes de enviar (SPEC-324):
  ☐ https://metamorfosisvital.com.co/elenaapp/privacidad abre → pegarla en App Store Connect (privacidad); revisar URL de soporte y correos de la ficha.
  ☐ metamorfosisvitaloficial@gmail.com recibe correo.
  ☐ firebase deploy --only hosting (public/privacy.html).
Riesgo aceptado (P1 de SPEC-323): quien esté en ayuno al actualizar con el aviso de 16 h activo puede recibirlo una vez con el texto viejo.
```

### 1.0.1+95 (SPEC-325, SPEC-327) — hotfix de seguridad del cribado; reemplaza al 94 si este no se envió

```
Build: 1.0.1+95   Fecha: 3-dic-2026   Rama/commit: fix/apple-1-4-1-fuentes (bump lo crea release_ios.sh)
Último build compilado: 1.0.1+94 (32d2ef0)   Último enviado: 1.0.1+90 (498651e)   Rango nuevo: 32d2ef0..HEAD
SPECs: todo lo del 94 + SPEC-325 (diabetes medicada con supervisión → 16:8; IMC 18,5–20 con diabetes usa el tope de la diabetes)
       + SPEC-327 ("Ninguna" en Diagnósticos no borra lo declarado en el paso 0). Ambas aprobadas 3-dic (excepción al congelamiento, seguridad).
1. format / analyze / test:          ☑ 0 cambios, 26 issues previos (0 nuevos), 3081 pruebas
2. Prueba de todas las pantallas:    ☑ en verde dentro de la corrida completa
3. qa-auditor (veredicto, fecha):    ☑ SPEC-325 APROBADO CON OBSERVACIONES 3-dic (524cac2..0785e6b; tabla de 192 casos, cambian 6)
                                       ☑ SPEC-327 y rango 32d2ef0..e0ddef7 APROBADO CON OBSERVACIONES 3-dic (sin bloqueantes)
   ciencia-coherencia (si aplica):   ☑ SPEC-325 COHERENTE 3-dic (texto del motivo y evidencia); SPEC-327 COHERENTE 3-dic.
                                       Textos implementados idénticos a los aprobados (verificado literal: health_disclaimer.dart:180-184).
4. validar.sh / release_ios.sh:      ☑ release_ios.sh: bump 400a415, build/ios/ipa/elena_app.ipa 3-dic 09:24, push hecho.
                                       (Xcode 27.2 tocó project.pbxproj y Runner.xcscheme al compilar: solo LastUpgradeVersion y listas vacías; descartados.)
5. Recorrido en TestFlight (Carlos): ☐  cuenta nueva ☐  cuenta con datos ☐  texto grande ☐
   Incluye (SPEC-327, CA-9 manual): «Antes de comenzar» con diabetes → Diagnósticos "Ninguna" → aparece "Esto no quita…
   Eso sigue limitando tu ayuno." → atrás: la marca sigue y "Siguiente" activo → al terminar, tope 14:10.
   Incluye (SPEC-325): con diabetes + supervisión, el selector muestra 18:6, 20:4, 22:2 y OMAD como no disponibles.
   Más lo pendiente del 94 (aviso de 16 h con texto grande, Privacidad/Términos con dominio y correo nuevos).
6. Crashlytics sin fatales nuevos:   ☐
Manual de Carlos (SPEC-324, del 94): URL de privacidad en App Store Connect, correo, firebase deploy --only hosting.
Antes de publicar (SPEC-325): contar en Firestore cuántas personas tienen diabetes medicada + supervisión y protocolo guardado por encima de 16:8.
Nota de trazabilidad: mensajes de 4ea6f16 y 0785e6b cruzados (ver SPEC-325). Lo borrado por "Ninguna" antes del 95 no se puede recuperar ni identificar (SPEC-327).
```

### 1.0.1+96 (SPEC-329 + ampliaciones A1–A7 y B1–B11, SPEC-330) — reemplaza al 95

```
Build: 1.0.1+96   Fecha: 5-dic-2026   Rama/commit: fix/apple-1-4-1-fuentes (bump lo crea release_ios.sh)
Último build compilado: 1.0.1+95 (400a415)   Último enviado: 1.0.1+90 (498651e) — si el 95 se envió, Carlos lo anota aquí   Rango nuevo: 400a415..HEAD
SPECs: SPEC-329 (fases del ayuno sin horas; ampliación A1–A7; ampliación 2 B1–B9; B10 y B11: meta con tope en toda la app)
       + SPEC-330 (emulador local y cuenta de prueba; el .ipa se comprueba sin modo de prueba). Aprobadas por Carlos (excepción al congelamiento).
       SPEC-331 (sueño) está solo como borrador: no entra.
1. format / analyze / test:          ☑ 0 cambios, 26 issues previos (0 nuevos), 3448 pruebas (qa-auditor sobre f13cefa, 5-dic)
2. Prueba de todas las pantallas:    ☑ todas_las_pantallas_test en verde dentro de la corrida completa
3. qa-auditor (veredicto, fecha):    ☑ SPEC-329 ampliación y SPEC-330 APROBADO CON OBSERVACIONES 4-dic
                                       ☑ B1–B9 APROBADO CON OBSERVACIONES 4-dic · B10 APROBADO 5-dic · B11 APROBADO 5-dic (sin bloqueantes)
   ciencia-coherencia (si aplica):   ☑ A1–A7 coherente con observaciones 4-dic · B1–B9 bloqueante → cerrado con B10/B11
                                       ☑ B11 COHERENTE 5-dic. Decisión de Carlos: alerta de dormir sin cambio para diabetes medicada.
4. validar.sh / release_ios.sh:      ☑ validar.sh VERDE sobre 3da130e (3448 pruebas, 69 reglas de Firestore). release_ios.sh: bump 8d20a09,
                                       build/ios/ipa/elena_app.ipa 5-dic 11:44 (61 MB), push hecho.
                                       "OK: el binario de Release no contiene el modo de prueba (ni el plist de demostración)."
5. Recorrido en TestFlight (Carlos): ☑  OK según Carlos, 5-dic-2026
   Incluye (SPEC-329): Reloj con tope 14:10 → 13 h "Llegas a tu meta en…", 14 h "Meta cumplida"; Hoy coincide.
   Incluye (B11): con tope, a la meta el botón de terminar no abre "fin anticipado" y el ayuno cuenta como completado.
   Incluye (B3): alerta de antes de dormir a ≥ 14 pt, sin rojo, ícono informativo, con letra al máximo. VoiceOver en el Reloj.
6. Crashlytics sin fatales nuevos:   ☑  OK según Carlos, 5-dic-2026
Decisión de Carlos (5-dic): el 96 NO se envía a revisión todavía; primero se prueba el widget (97, solo TestFlight).
Deuda declarada para antes de la 1.0.2 (no bloquea el 96): hitos de 16/18/24 h y "CONTINUAR AYUNANDO" para quien tiene tope;
_protocolHours del análisis; pruebas de cableado de racha y ciclo (qa-auditor B11); IMR con horas reales (requiere SPEC en app y sitio).
```

### 1.0.1+97 (SPEC-326 widget, sobre el 96) — SOLO TESTFLIGHT INTERNO, NO SE ENVÍA

```
Build: 1.0.1+97   Fecha: 5-dic-2026   Rama/commit: spec-326-widget (bump lo crea release_ios.sh)
Último build compilado: 1.0.1+96 (8d20a09)   Último enviado: 1.0.1+90 (498651e)   Rango nuevo: 8d20a09..HEAD (widget + merge 8531961)
SPECs: todo lo del 96 + SPEC-326 (widget de iPhone, aprobada 3-dic; logo A y textos de privacidad aprobados 4-dic)
       + integración con SPEC-329 B11 (8d3db32) + E6 con ayuno bloqueado (eceae6e, decisión de Carlos 5-dic).
Decisión de Carlos (5-dic): 97 solo para probar el widget en TestFlight interno. No se envía a revisión; la SPEC-326 sale después de la 1.0.2.
1. format / analyze / test:          ☑ 0 cambios, 26 issues previos (0 nuevos), 3627 pruebas (flutter-dev sobre 5a7b57d)
2. Prueba de todas las pantallas:    ☑ todas_las_pantallas_test en verde (incluye elena://hoy?src=widget y la franja del modo de prueba)
3. qa-auditor (veredicto, fecha):    ☑ widget hasta 46131af APROBADO (3/4-dic) · merge 8531961 + 8d3db32 APROBADO CON OBSERVACIONES 5-dic
   ciencia-coherencia (si aplica):   ☑ meta con tope del widget COHERENTE 5-dic · hallazgo de ayuno bloqueado → eceae6e (confirmación: ver abajo)
4. validar.sh / release_ios.sh:      ☑ validar.sh VERDE sobre d7100d1 (3627 pruebas, 69 reglas). release_ios.sh: bump a8c9814,
                                       build/ios/ipa/elena_app.ipa 5-dic 12:57 (62 MB), con ElenaWidget.appex. Push falló (rama sin upstream).
                                       "OK: el binario de Release no contiene el modo de prueba (ni el plist de demostración)."
5. Recorrido en TestFlight (Carlos): ☐  4 tamaños (inicio, bloqueo, StandBy, oscuro) ☐  se actualiza con la app cerrada (CA-2 a CA-5)
                                     ☐  tocar abre Hoy (CA-11) ☐  "Ocultar" con el iPhone bloqueado (CA-14) ☐  guía con letra grande (CA-18)
                                     ☐  pasos de la guía en tu iOS (CA-19) ☐  Google Sign-In sigue funcionando (CA-25) ☐  widget de bloqueo detectado (CA-20)
6. Crashlytics sin fatales nuevos:   ☐
Antes: Signing & Capabilities en Xcode (App Group group.com.metamorfosis.elena y target ElenaWidget registrados en la cuenta de Apple).
```

### 1.0.1+98 (SPEC-326 widget v2, diseño A, sobre el 97) — SOLO TESTFLIGHT INTERNO, NO SE ENVÍA

```
Build: 1.0.1+98   Fecha: 7-dic-2026   Rama/commit: spec-326-widget (bump lo crea release_ios.sh)
Último build compilado: 1.0.1+97 (a8c9814)   Último enviado: 1.0.1+90 (498651e)   Rango nuevo: a8c9814..HEAD
SPECs: todo lo del 97 + ampliación v2 de SPEC-326 (diseño A elegido por Carlos 5-dic; V2-1 a V2-8 en 7f5ecd9):
       logo, barra del ayuno hasta la meta, metas por forma, circular con hora de cierre y 4 tramos, paleta clara,
       "Meta cumplida" / "Metas" (corrige "Metas de hoy" + "2 de 4" montados en el 97). No incluye SPEC-331 (sueño).
Decisión de Carlos (5-dic): solo TestFlight interno para probar el widget. No se envía a revisión.
Decisión pendiente (valor por defecto aplicado): logo en el pequeño E3 → sin logo cuando no cabe.
1. format / analyze / test:          ☑ 0 cambios, 26 issues previos (0 nuevos), 3627 pruebas; Swift ElenaWidgetTests 12/12 (qa-auditor 7-dic)
2. Prueba de todas las pantallas:    ☑ sin cambios en Dart desde el 97 (incluida en flutter test)
3. qa-auditor (veredicto, fecha):    ☑ v2 c00d3ef..6064282 APROBADO 5-dic · ajustes 3698ad4 + 8a43763 APROBADO 7-dic
   ciencia-coherencia (si aplica):   no aplica (sin cálculos ni textos de salud nuevos; meta efectiva ya revisada en el 97)
4. validar.sh / release_ios.sh:      ☑ validar.sh --reglas VERDE sobre 8814ea3 (3627 pruebas, 69 reglas). release_ios.sh: bump 6e3d5bc (push OK),
                                       build/ios/ipa/elena_app.ipa 7-dic 08:42 (62 MB).
                                       "OK: el binario de Release no contiene el modo de prueba (ni el plist de demostración)."
5. Recorrido en TestFlight (Carlos): ☐  pequeño, rectangular y circular en inicio y bloqueo ☐  oscuro ☐  tintado (iOS 18) ☐  StandBy
                                     ☐  "Ocultar" con el iPhone bloqueado: solo logo, "Elena" y "Desbloquea para ver tu día"
                                     ☐  letra grande y máxima: sin texto montado ni cortado ☐  la barra avanza sola con la app cerrada
                                     ☐  VoiceOver ("Ayuno: meta cumplida", metas) ☐  tocar abre Hoy ☐  pendientes del 97 (puntos 5 y 6)
6. Crashlytics sin fatales nuevos:   ☐
```

### 1.0.1+99 (SPEC-326 ampliación V3: widget mediano, sobre el 98) — SOLO TESTFLIGHT INTERNO, NO SE ENVÍA

```
Build: 1.0.1+99   Fecha: 7-dic-2026   Rama/commit: spec-326-widget (bump lo crea release_ios.sh; Carlos lo hace con la sesión principal)
Último build compilado: 1.0.1+98 (6e3d5bc)   Último enviado: 1.0.1+90 (498651e)   Rango nuevo: 6e3d5bc..HEAD
SPECs: todo lo del 98 + ampliación V3 de SPEC-326 (aprobada por Carlos el 7-dic): widget mediano `systemMedium`
       ("lo mismo, en grande": estado del ayuno y los 4 pilares con nombre), `home_medium` en Analytics, paso 3 de
       la guía ("pequeño o el mediano") y "Comida" (no "Comidas") en el VoiceOver del pequeño. Sin datos nuevos.
Decisión de Carlos (7-dic): solo TestFlight interno, sin revisión (P-V3-3).
1. format / analyze / test:          ☑ dart format 0 cambios · flutter analyze 0 errores, 26 issues previos (0 nuevos) ·
                                       flutter test 3630 pruebas verdes (2 omitidas) · Swift ElenaWidgetTests 17/17
2. Prueba de todas las pantallas:    ☑ incluida en flutter test (sin cambios de rutas)
3. qa-auditor (veredicto, fecha):    ☑ APROBADO, 9-dic-2026 (rango 6cf7fb7..5a15d3f; sin bloqueantes; mutaciones mueren).
                                       Pregunta abierta aceptada por defecto: "Metas · X de 4" a Large en el mediano.
   ciencia-coherencia (si aplica):   no aplica (sin cálculos ni textos de salud)
4. validar.sh / release_ios.sh:      ☑ validar.sh --reglas VERDE sobre 5a15d3f, 9-dic 14:57 (3630 pruebas, 69/69 reglas, 24 avisos, 0 errores).
                                       release_ios.sh: ☑ bump 6414976 (push OK), .ipa 65,3 MB, sin modo de prueba en Release.
                                       9-dic: el 99 no se pudo usar en App Store Connect (Transporter: "-19232, ya cargada";
                                       Carlos lo anuló). Se recompiló como 1.0.1+100 con el mismo código: validar.sh --reglas
                                       VERDE sobre 7d8f8ee 17:10 (3630 pruebas, 69/69 reglas, 24 avisos, 0 errores), bump d654a72
                                       (push OK), .ipa 65,3 MB, sin modo de prueba. Los puntos 5 y 6 se recorren con el 100.
5. Recorrido en TestFlight (Carlos): ☐  solo un mediano: la fila de Perfil desaparece y vuelve al quitarlo ☐  tocar el mediano abre Hoy
                                     ☐  mediano y pequeño a la vez: mismos datos ☐  "Ocultar" con el iPhone bloqueado (vista Hoy): solo logo, "Elena" y "Desbloquea para ver tu día"
                                     ☐  claro, oscuro, tintado y letra grande: sin texto montado ni cortado ☐  VoiceOver (estado, "Metas de hoy, X de 4", cada pilar)
                                     ☐  paso 3 de la guía con el texto nuevo ☐  pendientes del 98 (punto 5) ☐  pendientes del 97 (puntos 5 y 6)
6. Crashlytics sin fatales nuevos:   ☐
```

### 1.0.1+101 (SPEC-326 ampliación V4: avance por pilar, sobre el 100, con SPEC-331 unida) — SOLO TESTFLIGHT INTERNO, NO SE ENVÍA

```
Build: 1.0.1+101 (número por confirmar; el bump lo crea release_ios.sh)   Fecha: 10-dic-2026   Rama/commit: spec-326-widget
Último build compilado: 1.0.1+100 (d654a72)   Último enviado: 1.0.1+90 (498651e)   Rango nuevo: d654a72..HEAD
SPECs: todo lo del 100 + ampliación V4 de SPEC-326 (aprobada por Carlos el 10-dic: litros, sin nombres de pilar, sueño
       estimado con "est.") + merge de spec-331-sueno (sueño con prioridad Apple Health). El build TAMBIÉN LLEVA SPEC-331;
       lo pendiente de esa SPEC (su prueba manual en TestFlight y el tope de calidad 0,7 del IMR) se sigue cerrando en ella.
Decisión de Carlos (10-dic): solo TestFlight interno, sin revisión. SPEC-326 sale a la App Store después de la 1.0.2.
1. format / analyze / test:          ☑ dart format 0 cambios · flutter analyze 0 errores, 26 issues previos (0 nuevos) ·
                                       flutter test 3896 pruebas verdes (2 omitidas) · Swift ElenaWidgetTests 30/30 (flutter-dev, código de 128c5da)
2. Prueba de todas las pantallas:    ☑ incluida en flutter test (sin cambios de rutas)
3. qa-auditor (veredicto, fecha):    ☑ APROBADO el 10-dic-2026 sobre 19d5207 (29/29 ElenaWidgetTests, 3895 flutter test).
                                       Después, 128c5da aplicó sus detalles (✓ con una sola condición); sin nueva auditoría
   ciencia-coherencia (si aplica):   ☑ COHERENTE el 10-dic-2026: revisó el código de V4 (PillarChecks.sleep con el estimado sin
                                       confirmar, agua en litros, anillo = ✓). Ver "Coherencia" de la SPEC, puntos 1 a 6.
   Aviso para TestFlight:            Hoy redondea el agua con toStringAsFixed(1) y con 2,45 L puede mostrar "2.5L de 2.5L" sin ✓,
                                       mientras el widget muestra "2,45 de 2,5 L". Lo corrige SPEC-332 (CA-6, incluye
                                       hydration_pillar_card.dart); no es un defecto del widget.
4. validar.sh / release_ios.sh:      validar.sh --reglas VERDE el 11-dic con el código de 128c5da, corrida antes del commit
                                       (3896 pruebas, 69/69 reglas, 24 avisos, 0 errores). Se repite sobre HEAD antes de compilar.
                                       release_ios.sh: ☐ pendiente
5. Recorrido en TestFlight (Carlos): ☐  sección 5, "Avance por pilar (ampliación V4)"  ☐  SPEC-331 (su recorrido manual)
                                     ☐  pendientes del 99/100 (punto 5)
6. Crashlytics sin fatales nuevos:   ☐
```
