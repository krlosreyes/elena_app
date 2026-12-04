// SPEC-330: siembra de cuentas de prueba en los emuladores locales.
//
// SOLO habla con los emuladores: las URL y el projectId están escritos aquí
// (no se leen del entorno), no usa `firebase-admin` ni credenciales de
// servicio, y NUNCA lee GOOGLE_APPLICATION_CREDENTIALS. Con un projectId
// `demo-*`, Firebase rechaza cualquier llamada a servicios reales.
//
// Uso: node scripts/emuladores/sembrar.mjs   (con los emuladores encendidos)
//
// Es idempotente: una cuenta que ya existe no se toca (ni su clave ni sus
// datos). `./scripts/emuladores.sh --reiniciar` borra los datos y siembra de
// nuevo con fechas de hoy.

import { randomInt } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

export const AUTH = 'http://localhost:9099';
export const FIRESTORE = 'http://localhost:8080';
export const PROYECTO = 'demo-elena';

const AQUI = dirname(fileURLToPath(import.meta.url));
const ARCHIVO_CUENTA = join(AQUI, 'cuenta_prueba.local');
const SEMILLA = join(AQUI, 'semilla');
const CUENTAS = ['completa', 'nueva', 'diabetes'];

/** Rechaza cualquier URL que no sea uno de los dos emuladores locales. */
export function urlPermitida(url) {
  return url.startsWith(`${AUTH}/`) || url.startsWith(`${FIRESTORE}/`);
}

/** `fetch` que solo acepta los emuladores (Bearer owner lo aceptan solo ellos). */
export async function llamar(url, { metodo = 'GET', cuerpo, fetchFn = fetch } = {}) {
  if (!urlPermitida(url)) {
    throw new Error(`URL no permitida (solo localhost:9099 y localhost:8080): ${url}`);
  }
  const res = await fetchFn(url, {
    method: metodo,
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer owner' },
    body: cuerpo === undefined ? undefined : JSON.stringify(cuerpo),
  });
  const texto = await res.text();
  if (!res.ok) throw new Error(`${metodo} ${url} → ${res.status} ${texto.slice(0, 200)}`);
  return texto ? JSON.parse(texto) : {};
}

/**
 * Marcadores de fecha: `$HOY`, `$HOY-30D`, `$HOY+14D`, `$HOY@07:00`,
 * `$HOY-1D@07:00`. Devuelve un Date, o el valor sin cambios si no es marcador.
 * Hora local del Mac, igual que el onboarding (`_timeToDateTime`).
 */
export function resolverMarcador(valor, ahora) {
  if (typeof valor !== 'string') return valor;
  const m = /^\$HOY(?:([+-])(\d+)D)?(?:@(\d{2}):(\d{2}))?$/.exec(valor);
  if (!m) return valor;
  const dias = m[2] ? Number(m[2]) * (m[1] === '-' ? -1 : 1) : 0;
  if (m[3] === undefined) {
    return new Date(ahora.getTime() + dias * 86400000);
  }
  return new Date(ahora.getFullYear(), ahora.getMonth(), ahora.getDate() + dias, Number(m[3]), Number(m[4]));
}

/** Resuelve marcadores de fecha y `$UID` en todo un árbol JSON. */
export function resolverArbol(valor, ahora, uid) {
  if (valor === '$UID') return uid;
  if (Array.isArray(valor)) return valor.map((v) => resolverArbol(v, ahora, uid));
  if (valor && typeof valor === 'object' && !(valor instanceof Date)) {
    return Object.fromEntries(
      Object.entries(valor).map(([k, v]) => [k, resolverArbol(v, ahora, uid)]),
    );
  }
  return resolverMarcador(valor, ahora);
}

/** Valor JS → valor tipado de la API REST de Firestore. */
export function aValorFirestore(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (v instanceof Date) return { timestampValue: v.toISOString() };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') {
    return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  }
  if (typeof v === 'string') return { stringValue: v };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(aValorFirestore) } };
  return { mapValue: { fields: aCampos(v) } };
}

export function aCampos(obj) {
  return Object.fromEntries(Object.entries(obj).map(([k, v]) => [k, aValorFirestore(v)]));
}

/** Clave de 20 caracteres con mayúsculas, minúsculas y dígitos. */
export function generarClave(aleatorio = randomInt) {
  const mayus = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  const minus = 'abcdefghijkmnopqrstuvwxyz';
  const digitos = '23456789';
  const todos = mayus + minus + digitos;
  const elegir = (s) => s[aleatorio(s.length)];
  const letras = [elegir(mayus), elegir(minus), elegir(digitos)];
  while (letras.length < 20) letras.push(elegir(todos));
  for (let i = letras.length - 1; i > 0; i--) {
    const j = aleatorio(i + 1);
    [letras[i], letras[j]] = [letras[j], letras[i]];
  }
  return letras.join('');
}

function leerClave() {
  if (!existsSync(ARCHIVO_CUENTA)) return null;
  const m = /^CLAVE=(.+)$/m.exec(readFileSync(ARCHIVO_CUENTA, 'utf8'));
  return m ? m[1].trim() : null;
}

function escribirArchivoDeCuenta(clave, correos) {
  writeFileSync(
    ARCHIVO_CUENTA,
    [
      '# Cuenta de prueba de los emuladores locales (no se versiona).',
      `CORREO_COMPLETA=${correos.completa}`,
      `CORREO_NUEVA=${correos.nueva}`,
      `CORREO_DIABETES=${correos.diabetes}`,
      `CLAVE=${clave}`,
      '',
    ].join('\n'),
    { mode: 0o600 },
  );
}

const ruta = {
  cuentas: `${AUTH}/identitytoolkit.googleapis.com/v1/projects/${PROYECTO}/accounts`,
  buscar: `${AUTH}/identitytoolkit.googleapis.com/v1/projects/${PROYECTO}/accounts:lookup`,
  actualizar: `${AUTH}/identitytoolkit.googleapis.com/v1/projects/${PROYECTO}/accounts:update`,
  doc: (p) => `${FIRESTORE}/v1/projects/${PROYECTO}/databases/(default)/documents/${p}`,
};

export async function comprobarEmuladores() {
  // Antes de escribir nada: si alguno no responde, se termina sin sembrar.
  for (const url of [`${AUTH}/`, `${FIRESTORE}/`]) {
    try {
      await fetch(url, { signal: AbortSignal.timeout(5000) });
    } catch (e) {
      throw new Error(`El emulador de ${url} no responde. No se sembró nada. (${e.message})`);
    }
  }
}

async function sembrarCuenta(nombre, clave, ahora) {
  const semilla = JSON.parse(readFileSync(join(SEMILLA, `${nombre}.json`), 'utf8'));
  const existente = await llamar(ruta.buscar, { metodo: 'POST', cuerpo: { email: [semilla.correo] } });
  if (existente.users?.length) {
    console.log(`  ${semilla.correo}: ya existe, no se toca.`);
    return false;
  }
  const creada = await llamar(ruta.cuentas, {
    metodo: 'POST',
    cuerpo: {
      email: semilla.correo,
      password: clave,
      displayName: semilla.nombre,
      emailVerified: true,
    },
  });
  const uid = creada.localId;
  const resuelta = resolverArbol(semilla, ahora, uid);

  const claims = Object.fromEntries(
    Object.entries(resuelta.claims ?? {}).map(([k, v]) => [k, v instanceof Date ? v.getTime() : v]),
  );
  if (Object.keys(claims).length) {
    await llamar(ruta.actualizar, {
      metodo: 'POST',
      cuerpo: { localId: uid, customAttributes: JSON.stringify(claims) },
    });
  }
  if (resuelta.perfil) {
    await llamar(ruta.doc(`users/${uid}`), { metodo: 'PATCH', cuerpo: { fields: aCampos(resuelta.perfil) } });
  }
  for (const [doc, datos] of Object.entries(resuelta.app_state ?? {})) {
    await llamar(ruta.doc(`users/${uid}/app_state/${doc}`), {
      metodo: 'PATCH',
      cuerpo: { fields: aCampos(datos) },
    });
  }
  console.log(`  ${semilla.correo}: sembrada.`);
  return true;
}

/**
 * Mensaje cuando la siembra falla DESPUÉS de haber empezado a escribir.
 * Una cuenta creada a medias (sin su perfil o sin sus datos) cuenta como
 * "ya existe" en la corrida siguiente y no se completa sola: la salida es
 * borrar los datos locales y sembrar de nuevo con `--reiniciar`.
 */
export function mensajeSiembraIncompleta(causa) {
  return (
    `${causa}\n` +
    'La siembra pudo quedar a medias. Cierra los emuladores y vuelve a correr con:\n' +
    '  ./scripts/emuladores.sh --reiniciar'
  );
}

async function principal() {
  await comprobarEmuladores();
  const ahora = new Date();
  let clave = leerClave();
  const nueva = clave === null;
  if (nueva) clave = generarClave();
  const correos = {};
  for (const n of CUENTAS) {
    correos[n] = JSON.parse(readFileSync(join(SEMILLA, `${n}.json`), 'utf8')).correo;
  }
  // La clave se guarda ANTES de crear las cuentas: si algo falla a la mitad,
  // la segunda corrida usa la misma clave.
  if (nueva) escribirArchivoDeCuenta(clave, correos);
  console.log('Sembrando cuentas de prueba en los emuladores locales (demo-elena):');
  try {
    for (const n of CUENTAS) await sembrarCuenta(n, clave, ahora);
  } catch (e) {
    throw new Error(mensajeSiembraIncompleta(e.message));
  }
  console.log(`Correo y clave: ${ARCHIVO_CUENTA}`);
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  principal().catch((e) => {
    console.error(`ERROR: ${e.message}`);
    process.exit(1);
  });
}
