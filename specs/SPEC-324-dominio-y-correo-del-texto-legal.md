# SPEC-324 — Dominio y correo del texto legal

Estado: APROBADA por Carlos el 1-dic-2026, con las recomendaciones de las preguntas abiertas · Prioridad: ALTA (texto legal visible con un dominio aparcado, antes de enviar a Apple) · Versión: 1.0.1, build 94

Rama: `fix/apple-1-4-1-fuentes` (HEAD e6b7db0, `pubspec.yaml` en 1.0.1+93). Relacionadas: SPEC-77 (textos legales en `legal_text.dart`), SPEC-318 (rutas legales siempre accesibles), SPEC-113 del sitio (política de Elena App en `metamorfosisvital.com.co/elenaapp/privacidad`), SPEC-323 (también en el build 94), pendiente anotado en `docs/RELEASE_CHECKLIST.md:192`.

## Decisiones de Carlos (1-dic)
1. **Dominio único:** `https://metamorfosisvital.com.co/`.
2. **Correo de contacto:** `metamorfosisvitaloficial@gmail.com`.
3. **Las marcas en redes no cambian:** `@Metamorfosisreal` en YouTube y Facebook se queda.
4. **Sale en el build 1.0.1+94.** Excepción al congelamiento, igual que SPEC-323.

Todo lo demás es propuesta. Lo que Carlos no ha dicho va en "Preguntas abiertas", con su valor por defecto.

## Problema (verificado en el código de e6b7db0)

**Qué ve la persona.** En Política de privacidad (`/legal/privacy`) y Términos de uso (`/legal/terms`), que se abren desde el inicio de sesión, el registro y Perfil:
- "…el sitio web Metamorfosis Real (https://metamorfosisreal.com), ambos parte del mismo ecosistema…" (`lib/src/features/auth/domain/legal_text.dart:59-61`).
- "Para ejercer estos derechos o reportar un problema con tus datos: contacto@metamorfosisreal.com." (`:110-111`, sección "Tus derechos").
- "Si detectas uso no autorizado, escríbenos inmediatamente a contacto@metamorfosisreal.com." (`:209-210`, términos, sección "Tu cuenta").

`metamorfosisreal.com` parece aparcado (`docs/RELEASE_CHECKLIST.md:192`), así que el canal para ejercer derechos sobre datos de salud (Ley 1581) no sirve.

**Qué usa el sitio (verificado en `~/Proyectos/Web_Site/metamorfosis-web`).** `astro.config.mjs:18` declara `site: 'https://metamorfosisvital.com.co'`. Las páginas legales usan `metamorfosisvitaloficial@gmail.com` y llaman a la marca "Metamorfosis Real":
- `src/pages/elenaapp/privacidad.astro` → `/elenaapp/privacidad`. Su cabecera dice: "El link a esta URL se pega literal en App Store Connect y Play Console como 'Privacy Policy URL'" (`:8-10`). Correo en `:70-72, 752-754`.
- `src/pages/privacidad.astro` → `/privacidad` (política del sitio).
- `src/pages/terminos.astro` → `/terminos`.
- `src/pages/elenasupport.astro` → `/elenasupport` (soporte).

Que existan en el código del sitio no prueba que estén publicadas; eso no se puede comprobar desde aquí (P1).

**La app no abre ninguna URL legal.** Los textos se muestran desde `legal_text.dart`. No hay enlaces a páginas del sitio en `lib/` (búsqueda de `https://` y `mailto:`).

### Apariciones de "metamorfosisreal" (búsqueda sin distinguir mayúsculas)

**`lib/`: textos visibles (entran)**
| Archivo:línea | Texto |
|---|---|
| `lib/src/features/auth/domain/legal_text.dart:60` | `Metamorfosis Real (https://metamorfosisreal.com)` |
| `lib/src/features/auth/domain/legal_text.dart:111` | `contacto@metamorfosisreal.com` (privacidad, "Tus derechos") |
| `lib/src/features/auth/domain/legal_text.dart:210` | `contacto@metamorfosisreal.com` (términos, "Tu cuenta") |

**`lib/`: comentarios (entran, sin cambio de comportamiento; ver CA-1)**
| Archivo:línea | Contexto |
|---|---|
| `lib/src/core/config/recaptcha_config.dart:8` | Lista de dominios para reCAPTCHA web |
| `lib/src/features/auth/data/firebase_auth_repository.dart:7` | Usuarios que vienen del sitio |
| `lib/src/features/auth/domain/app_account.dart:13` | Ídem |
| `lib/src/features/auth/providers/auth_providers.dart:5` | Ídem |
| `lib/src/features/onboarding/application/onboarding_controller.dart:90` | Ídem |
| `lib/src/shared/domain/models/user_model.dart:12` | Ídem |

**`lib/`: identificador técnico (no se toca)**
| Archivo:línea | Por qué no se toca |
|---|---|
| `lib/src/features/health_sync/application/samsung_health_service.dart:29` | Canal `com.metamorfosisreal.elena/samsung_health`. No es un dominio ni texto visible; su par está en Android (`SamsungHealthBridge.kt:40`). Cambiar uno sin el otro rompe el canal. No contiene "metamorfosisreal.com". |

**Fuera de `lib/`**
| Archivo:línea | Qué es | Decisión propuesta |
|---|---|---|
| `public/privacy.html:32, 48` | Copia web de la política (Firebase Hosting del proyecto `elena-app-2026-v1`; `public/index.html` redirige a ella). Dice "Generado desde legal_text.dart", pero no hay script que la genere | Ver P2 |
| `android/app/src/main/AndroidManifest.xml:94` | Host de deep links Android | Fuera (la app es solo iPhone) |
| `android/.../SamsungHealthBridge.kt:40` | Canal técnico | Fuera |
| `ios/` (Info.plist, `Runner.entitlements`, `.swift`, `project.pbxproj`), `pubspec.yaml`, `assets/`, `scripts/` | Sin apariciones. `Runner.entitlements` no declara Associated Domains | No aplica |
| `docs/LAUNCH_LISTINGS.md:18-20, 65, 70, 117, 140, 145, 179, 185, 189, 229, 267, 269, 275, 383-390` | Borrador de fichas de tienda (URLs y correos de soporte, legal y cuenta de revisión) | Fuera. Sirve de lista para el paso manual en App Store Connect (ver "Publicación") |
| `docs/DEEP_LINKS_SETUP.md:8-115`, `docs/PRODUCTION_HARDENING.md:16-23, 101, 112-113`, `docs/ROADMAP_PRODUCCION_10_10.md:389, 391` | Documentación de deep links y endurecimiento | Fuera |
| `specs/SPEC-78, 81, 84, 94, 193.1` | SPECs cerradas | Fuera (históricas) |

**Marca "Metamorfosis Real" (sin dominio):** aparece en textos visibles (`legal_text.dart:52, 60, 80`, `register_screen.dart:74`, `splash_screen.dart:33`, `set_password_screen.dart:108`, `firebase_auth_repository.dart:667`, `onboarding_screen.dart:2730`). El sitio usa la misma marca con el dominio nuevo. **No se cambia** (decisión 3 y coherencia con el sitio).

## Propósito
Que todo texto legal de la app dirija al sitio y al correo que de verdad funcionan (`metamorfosisvital.com.co` y `metamorfosisvitaloficial@gmail.com`), iguales a los que publica el sitio. Así quien quiera ejercer sus derechos sobre sus datos de salud tiene un canal real, y la app no muestra un dominio aparcado a la revisión de Apple.

## Historia
- Como persona que usa Elena, quiero que la política de privacidad me dé un correo que funcione, para pedir acceso, corrección o borrado de mis datos.

## Alcance
1. Las tres cadenas visibles de `legal_text.dart` (`:60, :111, :210`) con el dominio y el correo nuevos.
2. Los seis comentarios de `lib/` que nombran `metamorfosisreal.com` pasan a `metamorfosisvital.com.co`.
3. `public/privacy.html`, si se aprueba P2.
4. Versión y fecha de los textos legales, según P3.
5. Prueba que impide que vuelva a aparecer `metamorfosisreal.com` en `lib/`.

## Textos propuestos
| Dónde | Hoy | Propuesta |
|---|---|---|
| Privacidad, "Para qué usamos tus datos" (`:59-61`) | "…sitio web Metamorfosis Real (https://metamorfosisreal.com), ambos parte…" | "…sitio web Metamorfosis Real (https://metamorfosisvital.com.co/), ambos parte…" |
| Privacidad, "Tus derechos" (`:110-111`) | "…con tus datos: contacto@metamorfosisreal.com." | "…con tus datos: metamorfosisvitaloficial@gmail.com." |
| Términos, "Tu cuenta" (`:209-210`) | "…escríbenos inmediatamente a contacto@metamorfosisreal.com." | "…escríbenos inmediatamente a metamorfosisvitaloficial@gmail.com." |

La URL se escribe tal como la dio Carlos, con la barra final. El resto de cada párrafo no cambia.

## Criterios de aceptación

**CA-1. Sin el dominio viejo en `lib/`.** Una prueba recorre todos los archivos `.dart` de `lib/` (código y comentarios) y no encuentra "metamorfosisreal.com" (sin distinguir mayúsculas). El canal `com.metamorfosisreal.elena/samsung_health` no lo contiene y no cambia.

**CA-2. Sitio en la política.** La sección "Para qué usamos tus datos" de `kPrivacyPolicySections` contiene exactamente `Metamorfosis Real (https://metamorfosisvital.com.co/), ambos parte del mismo ecosistema de salud metabólica.`

**CA-3. Correo en la política.** La sección "Tus derechos" termina exactamente en `datos: metamorfosisvitaloficial@gmail.com.`

**CA-4. Correo en los términos.** La sección "Tu cuenta" de `kTermsOfServiceSections` termina exactamente en `escríbenos inmediatamente a metamorfosisvitaloficial@gmail.com.`

**CA-5. Ningún correo viejo.** Ningún título ni cuerpo de `kPrivacyPolicySections` ni de `kTermsOfServiceSections` contiene "contacto@" ni "@metamorfosisreal".

**CA-6. El resto del texto no cambia.** Fuera de los tres fragmentos de "Textos propuestos" y de lo que se apruebe en P3, cada sección (título y cuerpo) es igual, carácter por carácter, a e6b7db0. Mismo número y orden de secciones (`test/features/auth/legal_text_test.dart` en verde sin tocarlo).

**CA-7. Las pantallas legales se leen con texto grande.** `/legal/privacy` y `/legal/terms` a 320 y 390 pt de ancho, con el escalador 2,0 y 3,12 (envuelto en `MinSizeTextScaler`, como SPEC-322), no producen ninguna excepción de layout y el correo se ve completo (puede partirse en dos líneas, no cortarse). La prueba de SPEC-316 sigue pasando en las dos rutas.

**CA-8. Copia web** (solo si se aprueba P2). `public/privacy.html` no contiene "metamorfosisreal.com"; el enlace del sitio apunta a `https://metamorfosisvital.com.co/` y el `mailto:` a `metamorfosisvitaloficial@gmail.com`. El resto del archivo no cambia, salvo lo de P3.

**CA-9. Nada más cambia.** `git diff --stat e6b7db0 -- lib` muestra solo `legal_text.dart` y los seis archivos de comentarios. En los seis, el diff solo toca líneas de comentario.

## Casos borde
- **Usuarios existentes:** el texto va dentro de la app. Al actualizar al 94 cada persona ve el texto nuevo; quien siga en un build anterior ve el viejo hasta actualizar. No hay datos guardados que migrar y no se pide volver a aceptar nada (no existe ese mecanismo para la política; ver P3).
- **Sin red:** las pantallas legales usan textos locales y se abren sin conexión, como hoy.
- **Sin sesión o con cambio de cuenta:** las rutas legales se abren desde el inicio de sesión sin cuenta (SPEC-318). El texto no depende de la cuenta.
- **Correo largo con texto grande:** `metamorfosisvitaloficial@gmail.com` (34 caracteres, sin espacios) puede no caber en una línea en un iPhone de 320 pt con letra grande. Se acepta que se parta en dos líneas; no puede cortarse ni desbordar (CA-7).
- **El correo no se puede tocar:** hoy ningún correo de la app es un enlace. Sigue igual (fuera de alcance).
- **Zona horaria, varios ciclos el mismo día:** no aplican.
- **Cuenta de revisión de Apple:** `docs/LAUNCH_LISTINGS.md:179, 189` nombra una cuenta de demostración con dominio `metamorfosisreal.com`. Es un usuario de Firebase Auth, no un buzón; cambiar ese texto en App Store Connect sin cambiar la cuenta rompería el acceso del revisor. Esta SPEC no la toca.

## Fuera de alcance
- La marca "Metamorfosis Real" en textos visibles y `@Metamorfosisreal` en YouTube y Facebook (decisión 3).
- Contenido de la política más allá del dominio y el correo. La política de la app (versión 3, noviembre 2026) y la del sitio (`/elenaapp/privacidad`, "25 de mayo de 2026") no dicen lo mismo; alinearlas es otra SPEC.
- Enlazar desde la app a las páginas legales del sitio o hacer el correo tocable (`mailto:`).
- Un mecanismo para avisar o pedir nueva aceptación cuando cambia la política.
- Android (manifest, canal de Samsung Health), deep links y Associated Domains.
- Documentos de `docs/` y SPECs históricas.
- Cambios en el repo del sitio.
- Publicar `public/privacy.html` en Firebase Hosting: es un paso manual de Carlos (P2).

## Restricciones
- **Legibilidad 55+:** las pantallas legales no cambian de estilo. Con texto grande el correo se lee completo (CA-7). VoiceOver lee el correo como texto, igual que hoy.
- **Coherencia con el sitio:** el dominio y el correo quedan iguales a los del sitio (`astro.config.mjs:18`, `elenaapp/privacidad.astro:70-72`). No cambia ningún cálculo de salud.
- **Datos de salud y Ley 1581:** la política debe dar un canal real para ejercer derechos sobre datos sensibles (glucosa, HealthKit). Carlos confirma que el correo recibe mensajes antes del envío a Apple. Las pruebas no usan datos ni correos de personas reales.
- **Guía 5.1.1 de Apple:** la URL de política de privacidad de App Store Connect debe abrir y decir lo mismo que la app (paso manual, ver "Publicación").
- **Congelamiento:** excepción de Carlos (decisión 4). Solo textos y comentarios; ningún cambio de comportamiento.

## Pruebas requeridas
1. **Nueva:** barrido de `lib/` contra "metamorfosisreal.com" (CA-1). Debe fallar hoy con las 9 apariciones de la tabla; anotarlo en el registro de verificación.
2. **Nueva o ampliada** en `test/features/auth/legal_text_test.dart`: CA-2 a CA-5, y la caracterización de CA-6 (escrita contra e6b7db0 antes del cambio, con los tres fragmentos como única diferencia esperada).
3. **Nueva:** pantallas legales a 320 y 390 pt con escalador 2,0 y 3,12 (CA-7).
4. **Si se aprueba P2:** prueba que lee `public/privacy.html` (CA-8).
5. **Sin cambios, en verde:** `legal_text_test.dart` (las pruebas que ya tiene), `splash_screen_test.dart`, `no_voseo_test.dart` y la prueba de SPEC-316.

## Protocolo de no regresión
1. Antes de tocar `lib/`: `flutter test` completo en verde y número anotado; caracterización de CA-6 en verde contra e6b7db0.
2. Comprobar que la prueba 1 falla hoy por las 9 apariciones.
3. Después: CA-9 con `git diff --stat`; las pruebas del punto 5 sin modificar.
4. qa-auditor sobre los commits de la SPEC. ciencia-coherencia: no aplica (sin textos de salud).
5. TestFlight (Carlos): abrir Política de privacidad y Términos desde el inicio de sesión sin cuenta y desde Perfil, con texto normal y grande, y leer el dominio y el correo.
6. `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde antes de cada commit.

## Publicación
- Build 1.0.1+94 en `fix/apple-1-4-1-fuentes`, junto con SPEC-323.
- **Paso manual de Carlos en App Store Connect, antes de enviar el 94:** la "URL de la política de privacidad" debe coincidir con la decisión de esta SPEC (P1) y abrir en un navegador. `docs/LAUNCH_LISTINGS.md:65, 275` proponía `https://metamorfosisreal.com/elena/privacy`; si App Store Connect tiene esa URL, apunta a un dominio aparcado. Revisar también la URL de soporte (`/elenasupport` en el sitio) y los correos de contacto de la ficha. La cuenta de demostración no se cambia.
- Merge (no rebase) en `spec-310-coherencia-grasa` y `spec-313-primer-ayuno`. En los dos worktrees `legal_text.dart:60, 111, 210` y los seis comentarios son idénticos a esta rama (búsqueda de solo lectura); no se esperan conflictos.

## Preguntas abiertas (cada una con respuesta por defecto)

**Respondidas el 1-dic-2026: Carlos aprueba todas con la respuesta por defecto.**
- **P1. ¿Qué URL de política de privacidad va en App Store Connect?** → Por defecto: `https://metamorfosisvital.com.co/elenaapp/privacidad`. Existe en el código del sitio y su cabecera dice que es la URL de las tiendas. Carlos confirma en el navegador que abre antes de pegarla. Esta URL no se escribe en la app.
- **P2. ¿Se actualiza `public/privacy.html` (copia en Firebase Hosting)?** → Por defecto: **sí**, mismas dos sustituciones (dominio y correo, `:32, :48`) para que la copia web no contradiga a la app. Publicarla (`firebase deploy --only hosting`) queda como paso manual de Carlos, fuera de esta SPEC.
- **P3. ¿Se sube la versión de los textos legales?** El contacto del responsable cambia, y la política dice que avisará de cambios sustanciales. → Por defecto: **sí**, privacidad de 3 a 4 y términos de 1 a 2, con "Última actualización: diciembre 2026" y una nota de una línea ("se actualizaron el sitio web y el correo de contacto"). No se agrega ningún aviso ni nueva aceptación (no existe el mecanismo; fuera de alcance).

---

## Plan técnico (orientativo, no es requisito)

**Textos.** Sustituir los tres fragmentos en `legal_text.dart`. Si se aprueba P3: `kPrivacyPolicyVersion = 4`, `kTermsOfServiceVersion = 2` y los párrafos "Cambios a esta política" (`:168-176`) y "Cambios a estos términos" (`:232-238`).

**Barrido (CA-1).** Prueba que recorre `Directory('lib')` y lee cada `.dart`, como `no_voseo_test.dart` y `citation_coverage_test.dart`. Mensaje de fallo con archivo y línea.

**Comentarios.** Sustitución literal de `metamorfosisreal.com` por `metamorfosisvital.com.co` en los seis archivos. En `recaptcha_config.dart` cambia solo el dominio de la lista.

**Pantallas (CA-7).** Montaje de SPEC-316 (fuentes locales precargadas) con `MediaQuery` y `MinSizeTextScaler(TextScaler.linear(f))`, desplazando hasta el final para que se construyan todas las secciones.

**Orden de commits** (cada uno con `dart format`, `flutter analyze --no-fatal-infos` y `flutter test` en verde):
1. `SPEC-324: SPEC aprobada`. Solo este documento.
2. `SPEC-324: caracterización de los textos legales`. Prueba de CA-6 en verde contra e6b7db0.
3. `SPEC-324: el texto legal usa metamorfosisvital.com.co y el correo oficial`. Pruebas (comprobadas en rojo) y cambios en `lib/` (y `public/privacy.html` si P2).
4. `SPEC-324: registro de verificación`.
5. qa-auditor; correcciones en commits `SPEC-324: …`.

**Comandos para Carlos al terminar** (regla 6 de `CLAUDE.md`), propuesta:
```bash
cd ~/Proyectos/ElenaApp/elena_app
git checkout fix/apple-1-4-1-fuentes
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test test/features/auth/
flutter test test/router/todas_las_pantallas_test.dart --plain-name "/legal"
flutter test
grep -rni "metamorfosisreal.com" lib/ || echo "OK: sin dominio viejo en lib/"
# Si se aprobó P2, publicar la copia web (manual):
# firebase deploy --only hosting
# Build 94 (con SPEC-323 terminada y docs/RELEASE_CHECKLIST.md completo):
./scripts/validar.sh --reglas
./scripts/release_ios.sh
```
