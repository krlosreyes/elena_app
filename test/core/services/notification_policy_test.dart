// Fix notificaciones (2026-10-30): solo 8 tipos de aviso, uno por tipo.
// SPEC-321 (2026-11-29): sin tope de tipos activos.

import 'package:elena_app/src/core/services/notification_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Los 8 IDs de los 8 tipos.
const _los8Ids = {310, 311, 312, 108, 102, 611, 203, 400};

/// Preferencias guardadas con el formato v2 y, a propósito, la clave del
/// límite que escribían los builds anteriores (que ya no se lee).
Map<String, Object> _prefsV2(
  Iterable<NotificationKind> kinds, {
  Object? limite,
}) =>
    {
      'notificationPolicy.version': 2,
      'notificationPolicy.enabledKinds': [for (final k in kinds) k.name],
      if (limite != null) 'notificationPolicy.maxPerDay': limite,
    };

Future<void> _cargar(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  await NotificationPolicy.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    // El estado de la política es estático: se deja como estaba.
    SharedPreferences.setMockInitialValues({});
    await NotificationPolicy.save(enabled: NotificationPolicy.defaultEnabled);
  });

  group('NotificationPolicy', () {
    test('por defecto: los 3 avisos del día metabólico', () {
      final ids = NotificationPolicy.allowedIdsFor(
        NotificationPolicy.defaultEnabled,
      );
      expect(ids, {310, 311, 312});
    });

    test('con los 8 activos, se permiten los 8 IDs', () {
      final ids = NotificationPolicy.allowedIdsFor(
        NotificationKind.values.toSet(),
      );
      expect(ids, _los8Ids);
    });

    test('agua: solo el ID 400, nunca los 40 slots de antes', () {
      final ids = NotificationPolicy.allowedIdsFor(
        {NotificationKind.agua},
      );
      expect(ids, {400});
      for (var id = 401; id <= 439; id++) {
        expect(ids.contains(id), isFalse);
      }
    });

    test('bloquea hitos, check-ins, rutina de sueño y muro de pago', () {
      final ids = NotificationPolicy.allowedIdsFor(
        NotificationPolicy.defaultEnabled,
      );
      for (final blocked in [
        100, 101, 102, 103, 104, 105, 107, 108, 109, 611, // de reloj
        200, 201, 202, 203, // hitos de ayuno (203 solo si se activa)
        300, 301, 450, 500, 501, 600, 601, 602, 603, 610,
      ]) {
        expect(ids.contains(blocked), isFalse, reason: 'ID $blocked');
      }
    });

    test('SPEC-321 CA-8: con los 8 activos el filtro de IDs se conserva', () {
      final ids = NotificationPolicy.allowedIdsFor(
        NotificationKind.values.toSet(),
      );
      expect(ids, _los8Ids);

      final bloqueados = [
        100, 101, 103, 104, 105, 107, 109, // circadianas
        200, 201, 202, // hitos de ayuno
        300, 301, // cierre automático / próxima comida
        for (var id = 401; id <= 450; id++) id, // agua repetida y snooze
        500, 501, // muro de pago
        600, 601, 602, 603, 610, // check-ins y rutina de sueño
      ];
      for (final id in bloqueados) {
        expect(ids.contains(id), isFalse,
            reason: 'ID $id debe seguir bloqueado');
      }

      final targets = NotificationPolicy.purgeTargets(ids);
      expect(targets, containsAll(bloqueados));
      for (final permitido in _los8Ids) {
        expect(targets, isNot(contains(permitido)), reason: 'ID $permitido');
      }
      expect(targets, isNot(contains(700)));
    });

    test('la purga cancela todo lo conocido salvo lo permitido y el 700', () {
      final allowed = {310, 311, 312};
      final targets = NotificationPolicy.purgeTargets(allowed);
      expect(targets, isNot(contains(310)));
      expect(targets, isNot(contains(311)));
      expect(targets, isNot(contains(312)));
      expect(targets, isNot(contains(700)));
      expect(targets,
          containsAll([100, 101, 108, 200, 400, 439, 500, 600, 610, 611]));
    });

    test('migra una configuración v1 guardada a los nuevos defaults', () async {
      SharedPreferences.setMockInitialValues({
        'notificationPolicy.enabledKinds': ['manana', 'comidas', 'sueno'],
        'notificationPolicy.maxPerDay': 3,
      });
      await NotificationPolicy.load();
      expect(NotificationPolicy.enabled, NotificationPolicy.defaultEnabled);
      expect(NotificationPolicy.allows(311), isTrue);
      expect(NotificationPolicy.allows(108), isFalse);
    });

    test('guarda y carga los tipos activos', () async {
      SharedPreferences.setMockInitialValues({});
      await NotificationPolicy.save(
        enabled: {NotificationKind.manana, NotificationKind.agua},
      );
      await NotificationPolicy.load();
      expect(NotificationPolicy.enabled,
          {NotificationKind.manana, NotificationKind.agua});
      expect(NotificationPolicy.allows(400), isTrue);
      expect(NotificationPolicy.allows(611), isFalse);
    });

    test('SPEC-321: guardar no escribe ni toca la clave del límite', () async {
      SharedPreferences.setMockInitialValues({
        'notificationPolicy.maxPerDay': 1,
      });
      await NotificationPolicy.save(enabled: NotificationKind.values.toSet());
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('notificationPolicy.maxPerDay'), 1,
          reason: 'un build anterior sigue leyendo el límite que tenía');
      expect(
          prefs.getStringList('notificationPolicy.enabledKinds'), hasLength(8));
    });

    test('SPEC-321 CA-7: instalación nueva, solo los 3 del día metabólico',
        () async {
      // Antes, un estado distinto en memoria, para comprobar que load() lo
      // vuelve a los valores de fábrica.
      await NotificationPolicy.save(enabled: NotificationKind.values.toSet());
      await _cargar({});

      expect(
        NotificationPolicy.effectiveKinds(NotificationPolicy.enabled),
        [
          NotificationKind.cicloCierre,
          NotificationKind.cicloRescate,
          NotificationKind.cicloVentana,
        ],
        reason: 'en el orden actual de las filas',
      );
      expect(
        NotificationPolicy.allowedIdsFor(NotificationPolicy.enabled),
        {310, 311, 312},
      );
      for (final id in _los8Ids) {
        expect(NotificationPolicy.allows(id), {310, 311, 312}.contains(id),
            reason: 'ID $id');
      }
    });
  });

  // SPEC-321 CA-9: el límite guardado por builds anteriores se ignora y lo que
  // se envía es exactamente lo que está activo.
  group('SPEC-321 CA-9: preferencias guardadas por builds anteriores', () {
    const ciclo = [
      NotificationKind.cicloVentana,
      NotificationKind.cicloCierre,
      NotificationKind.cicloRescate,
    ];

    final filas = <String,
        ({
      Map<String, Object> prefs,
      Set<NotificationKind> activos,
      Set<int> ids,
    })>{
      'v2, {cicloCierre}, límite 1': (
        prefs: _prefsV2([NotificationKind.cicloCierre], limite: 1),
        activos: {NotificationKind.cicloCierre},
        ids: {311},
      ),
      'v2, los 3 del ciclo, límite 3': (
        prefs: _prefsV2(ciclo, limite: 3),
        activos: ciclo.toSet(),
        ids: {310, 311, 312},
      ),
      'v2, {manana, agua}, límite 2': (
        prefs: _prefsV2(
          [NotificationKind.manana, NotificationKind.agua],
          limite: 2,
        ),
        activos: {NotificationKind.manana, NotificationKind.agua},
        ids: {108, 400},
      ),
      'v2, los 8 tipos, límite 3': (
        prefs: _prefsV2(NotificationKind.values, limite: 3),
        activos: NotificationKind.values.toSet(),
        ids: _los8Ids,
      ),
      'v2, sin clave de límite': (
        prefs: _prefsV2([NotificationKind.sueno, NotificationKind.ayuno]),
        activos: {NotificationKind.sueno, NotificationKind.ayuno},
        ids: {611, 203},
      ),
      'v2, límite 0': (
        prefs: _prefsV2(
          [NotificationKind.sueno, NotificationKind.ayuno],
          limite: 0,
        ),
        activos: {NotificationKind.sueno, NotificationKind.ayuno},
        ids: {611, 203},
      ),
      'v2, límite 99': (
        prefs: _prefsV2(
          [NotificationKind.sueno, NotificationKind.ayuno],
          limite: 99,
        ),
        activos: {NotificationKind.sueno, NotificationKind.ayuno},
        ids: {611, 203},
      ),
      'v1 (antes del build 74)': (
        prefs: {
          'notificationPolicy.enabledKinds': ['manana', 'comidas', 'sueno'],
          'notificationPolicy.maxPerDay': 3,
        },
        activos: ciclo.toSet(),
        ids: {310, 311, 312},
      ),
    };

    for (final e in filas.entries) {
      test(e.key, () async {
        // Estado previo distinto, para que cargar tenga que cambiarlo.
        await NotificationPolicy.save(enabled: NotificationKind.values.toSet());
        await _cargar(e.value.prefs);

        expect(NotificationPolicy.enabled, e.value.activos);
        expect(
          NotificationPolicy.allowedIdsFor(NotificationPolicy.enabled),
          e.value.ids,
        );
        for (final id in _los8Ids) {
          expect(NotificationPolicy.allows(id), e.value.ids.contains(id),
              reason: 'ID $id');
        }
      });
    }
  });
}
