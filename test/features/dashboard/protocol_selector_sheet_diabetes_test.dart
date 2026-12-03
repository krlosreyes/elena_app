// SPEC-325 CA-6: con diabetes medicada y supervisión médica declarada, el
// selector de protocolos muestra 18:6, 20:4, 22:2 y OMAD como no
// disponibles; 16:8 sigue disponible.

import 'package:elena_app/src/features/dashboard/presentation/widgets/protocol_selector_sheet.dart';
import 'package:elena_app/src/features/streak/domain/fasting_eligibility.dart';
import 'package:elena_app/src/shared/domain/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('diabetes medicada + supervisión: 4 protocolos NO DISPONIBLE',
      (tester) async {
    final eligibility = FastingEligibility.assess(
      UserModel(
        age: 60,
        gender: 'F',
        weight: 65,
        height: 165,
        pathologies: const [
          FastingPathologyFlags.diabetesMedicada,
          FastingPathologyFlags.supervisionMedicaActiva,
        ],
        profile: CircadianProfile(
          wakeUpTime: DateTime(2026, 1, 1, 7),
          sleepTime: DateTime(2026, 1, 1, 23),
        ),
      ),
    );

    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProtocolSelectorSheet(
            currentProtocol: '16:8',
            eligibility: eligibility,
          ),
        ),
      ),
    );

    // Exactamente 4 tarjetas bloqueadas: 18:6, 20:4, 22:2 y OMAD.
    expect(find.text('NO DISPONIBLE'), findsNWidgets(4));
    for (final code in ['18:6', '20:4', '22:2', 'OMAD']) {
      expect(eligibility.allows(code), isFalse, reason: code);
    }
    expect(eligibility.allows('16:8'), isTrue);
  });
}
