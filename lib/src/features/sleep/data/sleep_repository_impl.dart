// SPEC-50: implementación concreta del SleepRepository.
//
// Orquesta DataSource (storage) + Mapper (translation). Separa la
// lógica "qué leer/escribir" (source) de "cómo se ve en el dominio"
// (mapper). Ambos son inyectables — tests pueden usar fakes sin
// Firestore real.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:elena_app/src/core/services/app_logger.dart';
import 'package:elena_app/src/features/sleep/data/mappers/sleep_log_mapper.dart';
import 'package:elena_app/src/features/sleep/data/sources/firestore_sleep_v1_source.dart';
import 'package:elena_app/src/features/sleep/data/sources/sleep_data_source.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_log.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_night_priority.dart';
import 'package:elena_app/src/features/sleep/domain/sleep_repository.dart';

class SleepRepositoryImpl implements SleepRepository {
  final SleepDataSource _source;
  final SleepLogMapper _mapper;

  SleepRepositoryImpl({
    required SleepDataSource source,
    SleepLogMapper mapper = const SleepLogMapper(),
  })  : _source = source,
        _mapper = mapper;

  /// 17-jul (bulletproofing, Carlos: "el anillo de sueño no muestra el
  /// dato correcto"): ventana de documentos recientes que evaluamos
  /// para resolver "cuál es el sueño vigente". No usamos `streamLatest`
  /// del source (que es literalmente "el doc con wokeUp más tardío",
  /// SIN importar su origen) porque eso deja a cualquier documento
  /// automático viejo con un wokeUp posterior al del registro real del
  /// usuario ganando PARA SIEMPRE — incluyendo datos que ya quedaron
  /// mal escritos en Firestore ANTES del guard "manual gana" agregado a
  /// `HealthImportService`. Ese guard solo previene escrituras futuras;
  /// no repara lo que ya existe. 10 alcanza sobrado para cubrir varias
  /// noches de historial reciente, incluyendo duplicados.
  static const int _kLatestResolutionWindow = 10;

  @override
  Stream<SleepLog?> watchLatest(String userId) {
    // Resolvemos "el sueño vigente" a partir de la ventana reciente en
    // vez de confiar ciegamente en un solo doc — ver `_resolveLatest`.
    // Esta resolución corre en cada emisión del stream (lectura), así
    // que autorepara datos viejos corruptos sin necesitar migrar
    // Firestore.
    return watchRecent(userId, limit: _kLatestResolutionWindow)
        .map(_resolveLatest);
  }

  /// Agrupa [recent] por noche de atribución (mismo criterio que
  /// `SleepNotifier._attributionDocId`: día del punto medio del
  /// intervalo `[fellAsleep, wokeUp]`) y devuelve el sueño vigente de
  /// la noche MÁS RECIENTE que tenga un dato válido.
  ///
  /// SPEC-331: dentro de la noche manda la prioridad de Carlos
  /// (`suenoDeLaNoche`): 1) Apple Health, 2) "En cama" de Apple Health,
  /// 3) lo que la persona registró a mano, 4) el estimado confirmado. Esto
  /// reemplaza el "manual gana" del 17-jul (bc8338a, ec9e047) frente a Apple
  /// Health; frente al estimado el manual sigue ganando. El filtro nocturno
  /// del 17-jul (siestas y fragmentos fuera) se aplica igual, salvo al
  /// estimado.
  ///
  /// `null` si [recent] está vacía o ninguna noche tiene dato válido.
  static SleepLog? _resolveLatest(List<SleepLog> recent) {
    if (recent.isEmpty) {
      AppLogger.debug('[SleepRepositoryImpl] watchLatest: ventana vacía');
      return null;
    }

    final porNoche = suenoPorNoche(recent);
    if (porNoche.isEmpty) {
      AppLogger.debug(
        '[SleepRepositoryImpl] watchLatest: ${recent.length} docs en '
        'ventana, ninguno nocturno-de-calidad (solo siestas/fragmentos)',
      );
      return null;
    }
    final resolved = porNoche.first;
    // Diagnóstico: solo id y procedencia (SPEC-331, datos de salud fuera de
    // los registros).
    AppLogger.debug(
      '[SleepRepositoryImpl] watchLatest: ${recent.length} docs en '
      'ventana, resuelto=${resolved.id} (${fuenteDeSueno(resolved).name})',
    );
    return resolved;
  }

  /// SPEC-331 (CA-9): un sueño por noche — el ganador de la prioridad —,
  /// de la noche más reciente a la más antigua. Lo usan el gráfico de Sueño
  /// de Análisis y la tarjeta semanal. [limit] es la ventana de DOCUMENTOS
  /// leídos (igual que `watchRecent`); nunca se rellenan noches sin
  /// documento con estimados.
  @override
  Stream<List<SleepLog>> watchPorNoche(String userId, {int limit = 7}) {
    return watchRecent(userId, limit: limit).map(suenoPorNoche);
  }

  @override
  Stream<List<SleepLog>> watchRecent(String userId, {int limit = 7}) {
    return _source.streamRecent(userId: userId, limit: limit).map((maps) {
      final out = <SleepLog>[];
      for (final map in maps) {
        final docId = map['__docId'] as String? ?? '';
        final body = Map<String, dynamic>.from(map)..remove('__docId');
        try {
          out.add(_mapper.fromMap(body, docId: docId));
        } catch (_) {
          // Docs corruptos se descartan en silencio (mismo patrón que
          // watchLatest). Si toda la lista llega corrupta, devolvemos
          // lista vacía y el widget cae a empty state.
        }
      }
      return out;
    });
  }

  // 17-jul: lectura puntual por id — ver comentario en el contrato.
  @override
  Future<SleepLog?> getById(String userId, String docId) async {
    final map = await _source.fetchById(userId: userId, docId: docId);
    if (map == null) return null;
    final resolvedDocId = map['__docId'] as String? ?? docId;
    final body = Map<String, dynamic>.from(map)..remove('__docId');
    try {
      return _mapper.fromMap(body, docId: resolvedDocId);
    } catch (_) {
      // Mismo criterio que watchLatest/watchRecent: doc corrupto → null,
      // no crashear. El caller (guard "manual gana") trata esto igual
      // que "no existe" — conservador: si no podemos confirmar que hay
      // un manual válido, no bloqueamos el import automático.
      return null;
    }
  }

  @override
  Future<void> save(String userId, SleepLog log) async {
    final data = _mapper.toMap(log);
    await _source.persist(userId: userId, docId: log.id, data: data);
  }

  @override
  Future<void> delete(String userId, String logId) async {
    await _source.deleteDoc(userId: userId, docId: logId);
  }
}

// ─────────────────────────────────────────────────────────────────────
// Provider
// ─────────────────────────────────────────────────────────────────────

/// SPEC-50: provider único del SleepRepository. Notifiers consumen
/// `ref.read(sleepRepositoryProvider)` en lugar de `userRepositoryProvider`
/// para todo lo relacionado a sueño.
final sleepRepositoryProvider = Provider<SleepRepository>((ref) {
  return SleepRepositoryImpl(
    source: FirestoreSleepV1Source(),
  );
});
