// Autoprueba de la siembra (estilo seed_demo_reviewer.selftest.js).
// Uso: node scripts/emuladores/sembrar.selftest.mjs
// No necesita emuladores: comprueba la lógica pura y que, sin emulador, termina con error
// sin escribir nada.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import {
  aCampos,
  aValorFirestore,
  generarClave,
  llamar,
  mensajeSiembraIncompleta,
  resolverArbol,
  resolverMarcador,
  urlPermitida,
} from './sembrar.mjs';

const AQUI = dirname(fileURLToPath(import.meta.url));

// URL: solo los dos emuladores locales (CA-18).
assert.equal(urlPermitida('http://localhost:9099/identitytoolkit.googleapis.com/v1/x'), true);
assert.equal(urlPermitida('http://localhost:8080/v1/projects/demo-elena/x'), true);
for (const mala of [
  'https://firestore.googleapis.com/v1/projects/elena-app-2026-v1/databases/(default)/documents',
  'https://identitytoolkit.googleapis.com/v1/accounts',
  'http://localhost:9099.evil.com/x',
  'http://127.0.0.1:8080/x',
  'http://localhost:8081/x',
]) {
  assert.equal(urlPermitida(mala), false, mala);
  await assert.rejects(llamar(mala, { fetchFn: () => assert.fail('no debe llamar') }), /URL no permitida/);
}

// Marcadores de fecha.
const ahora = new Date(2026, 11, 3, 15, 30);
assert.equal(resolverMarcador('$HOY', ahora).getTime(), ahora.getTime());
assert.equal(resolverMarcador('$HOY-30D', ahora).getTime(), ahora.getTime() - 30 * 86400000);
assert.equal(resolverMarcador('$HOY+14D', ahora).getTime(), ahora.getTime() + 14 * 86400000);
const manana = resolverMarcador('$HOY+1D@07:05', ahora);
assert.deepEqual([manana.getFullYear(), manana.getMonth(), manana.getDate(), manana.getHours(), manana.getMinutes()], [2026, 11, 4, 7, 5]);
assert.equal(resolverMarcador('16:8', ahora), '16:8');
assert.equal(resolverMarcador('$HOYX', ahora), '$HOYX');
assert.equal(resolverArbol({ id: '$UID', l: ['$UID'] }, ahora, 'abc').l[0], 'abc');

// Valores de Firestore.
assert.deepEqual(aValorFirestore(5), { integerValue: '5' });
assert.deepEqual(aValorFirestore(5.5), { doubleValue: 5.5 });
assert.deepEqual(aValorFirestore(null), { nullValue: null });
assert.deepEqual(aValorFirestore(['a']), { arrayValue: { values: [{ stringValue: 'a' }] } });
assert.deepEqual(aCampos({ a: { b: true } }), { a: { mapValue: { fields: { b: { booleanValue: true } } } } });
assert.equal(aValorFirestore(new Date(0)).timestampValue, '1970-01-01T00:00:00.000Z');

// Clave: 20 caracteres con mayúscula, minúscula y dígito; no se repite.
const c1 = generarClave();
assert.equal(c1.length, 20);
assert.match(c1, /[A-Z]/);
assert.match(c1, /[a-z]/);
assert.match(c1, /[0-9]/);
assert.notEqual(c1, generarClave());

// La semilla no usa credenciales ni firebase-admin ni el entorno (CA-18).
const codigo = readFileSync(join(AQUI, 'sembrar.mjs'), 'utf8').split('\n').filter((l) => !l.trim().startsWith('//')).join('\n');
assert.ok(!/GOOGLE_APPLICATION_CREDENTIALS/.test(codigo.replace(/\/\/.*$/gm, '')));
assert.ok(!/firebase-admin/.test(codigo));
assert.ok(!/process\.env/.test(codigo));

// B7: si la siembra falla a medias, el mensaje conserva la causa y sugiere
// volver a correr con --reiniciar.
const aviso = mensajeSiembraIncompleta('PATCH http://localhost:8080/x → 500');
assert.match(aviso, /^PATCH http:\/\/localhost:8080\/x → 500\n/);
assert.match(aviso, /a medias/);
assert.match(aviso, /\.\/scripts\/emuladores\.sh --reiniciar/);

// Sin emulador: termina con error y no escribe el archivo de cuenta.
const local = join(AQUI, 'cuenta_prueba.local');
const existiaAntes = existsSync(local);
const r = spawnSync(process.execPath, [join(AQUI, 'sembrar.mjs')], { encoding: 'utf8', timeout: 20000 });
// Si hay emuladores encendidos esta parte no aplica; se detecta por el mensaje.
if (/no responde/.test(r.stderr)) {
  assert.notEqual(r.status, 0);
  assert.equal(existsSync(local), existiaAntes, 'no debe crear el archivo sin emulador');
  console.log('OK (sin emulador: termina con error y sin escribir).');
} else {
  console.log('OK (hay emuladores encendidos: se omitió la prueba sin emulador).');
}
