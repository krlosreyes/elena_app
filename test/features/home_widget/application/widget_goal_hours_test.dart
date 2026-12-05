// SPEC-326 / SPEC-329 B11 — La meta del widget es la meta efectiva con tope
// del cribado, la misma de Hoy y el Reloj (no el protocolo guardado a secas).

import 'package:elena_app/src/features/auth/domain/app_account.dart';
import 'package:elena_app/src/features/auth/providers/auth_providers.dart';
import 'package:elena_app/src/features/fasting/application/fasting_notifier.dart';
import 'package:elena_app/src/features/fasting/domain/fasting_status.dart';
import 'package:elena_app/src/features/home_widget/application/home_widget_providers.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_snapshot.dart';
import 'package:elena_app/src/features/metabolic_cycle/application/metabolic_cycle_providers.dart';
import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:elena_app/src/shared/providers/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pillar_fakes.dart';

class _FakeFasting extends StateNotifier<FastingState>
    implements FastingNotifier {
  _FakeFasting(super.s);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

UserModel _usuario(List<String> pathologies, {String protocolo = '22:2'}) =>
    UserModel(
      age: 40,
      gender: 'F',
      weight: 65,
      height: 165,
      pathologies: pathologies,
      fastingProtocol: protocolo,
      profile: CircadianProfile(
        wakeUpTime: DateTime(2026, 1, 1, 6),
        sleepTime: DateTime(2026, 1, 1, 22, 30),
      ),
    );

final _inicio = DateTime(2026, 12, 3, 8);

Future<WidgetSnapshotInputs> _inputs(UserModel user,
    {bool ayunando = true}) async {
  final container = ProviderContainer(overrides: [
    ...pillarOverrides(user: user),
    authStateProvider.overrideWith(
      (ref) => Stream<AppAccount?>.value(const AppAccount(
        uid: 'cuenta-a',
        email: 'a@prueba.test',
        profileStatus: AppProfileStatus.completeProfile,
      )),
    ),
    lastFastingIntervalProvider.overrideWith((ref) => Stream.value(null)),
    currentMetabolicCycleProvider.overrideWith((ref) => Stream.value(null)),
    fastingProvider.overrideWith(
      (ref) => _FakeFasting(FastingState(
        isActive: ayunando,
        startTime: ayunando ? _inicio : null,
        fastingProtocol: user.fastingProtocol,
      )),
    ),
  ]);
  addTearDown(container.dispose);
  container.listen(widgetSnapshotInputsProvider, (_, __) {});
  await container.read(authStateProvider.future);
  await container.read(currentUserStreamProvider.future);
  await container.read(lastFastingIntervalProvider.future);
  await container.read(currentMetabolicCycleProvider.future);
  return container.read(widgetSnapshotInputsProvider);
}

WidgetState _estadoA(WidgetSnapshotInputs i, Duration t) {
  final ahora = _inicio.add(t);
  return resolveWidgetDisplay(i.build(ahora), now: ahora).state;
}

void main() {
  test('22:2 guardado con tope de 16 h: meta cumplida a las 16 h, no a las 22',
      () async {
    final i = await _inputs(_usuario([
      FastingPathologyFlags.diabetesMedicada,
      FastingPathologyFlags.supervisionMedicaActiva,
    ]));
    expect(i.protocolHours, 16);
    expect(_estadoA(i, const Duration(hours: 15, minutes: 59)),
        WidgetState.e1Fasting);
    expect(_estadoA(i, const Duration(hours: 16)), WidgetState.e2GoalReached);
    expect(_estadoA(i, const Duration(hours: 20)), WidgetState.e2GoalReached);
  });

  test('sin tope (sin condiciones) la meta sigue siendo la del protocolo',
      () async {
    final i = await _inputs(_usuario(const ['Ninguna']));
    expect(i.protocolHours, 22);
    expect(_estadoA(i, const Duration(hours: 16)), WidgetState.e1Fasting);
    expect(_estadoA(i, const Duration(hours: 22)), WidgetState.e2GoalReached);
  });

  test('protocolo "Ninguno" sigue en 0 (E6)', () async {
    final i = await _inputs(_usuario(const ['Ninguna'], protocolo: 'Ninguno'));
    expect(i.protocolHours, 0);
  });

  test('ayuno bloqueado por el cribado, sin ayuno en curso: E6 (SPEC-326)',
      () async {
    final i = await _inputs(
      _usuario(const [FastingPathologyFlags.embarazoLactancia],
          protocolo: '16:8'),
      ayunando: false,
    );
    expect(i.protocolHours, 0);
    expect(_estadoA(i, const Duration(hours: 1)), WidgetState.e6NoFast);
  });

  test('ayuno bloqueado con un ayuno en curso: E6, no E1 ni E2', () async {
    final i = await _inputs(_usuario(
        const [FastingPathologyFlags.trastornoAlimentario],
        protocolo: '16:8'));
    expect(i.fastingActive, isTrue);
    expect(i.protocolHours, 0);
    expect(_estadoA(i, const Duration(hours: 2)), WidgetState.e6NoFast);
    expect(_estadoA(i, const Duration(hours: 20)), WidgetState.e6NoFast);
  });

  test('bloqueado por IMC bajo (peso registrado después del onboarding): E6',
      () async {
    final u = _usuario(const ['Ninguna'], protocolo: '16:8')
        .copyWith(weight: 48, height: 170);
    final i = await _inputs(u, ayunando: false);
    expect(i.protocolHours, 0);
    expect(_estadoA(i, const Duration(hours: 1)), WidgetState.e6NoFast);
  });

  test('"Ninguno" con un tope activo sigue en 0 (E6)', () async {
    final i = await _inputs(_usuario(
      const [FastingPathologyFlags.diabetesMedicada],
      protocolo: 'Ninguno',
    ));
    expect(i.protocolHours, 0);
  });
}
