// SPEC-326 — Pruebas Swift de la lógica del widget. Leen el MISMO archivo de
// casos que la prueba Dart (`Fixtures/widget_cases.json`): si una de las dos
// lenguas cambia la regla sin la otra, una prueba falla.
//
// Se compilan junto con WidgetSnapshot.swift y WidgetDisplayLogic.swift (sin
// SwiftUI ni WidgetKit): no necesitan abrir la app.

import WidgetKit
import XCTest

final class WidgetLogicTests: XCTestCase {

    private func loadCases() throws -> [[String: Any]] {
        let bundle = Bundle(for: WidgetLogicTests.self)
        let url = try XCTUnwrap(
            bundle.url(forResource: "widget_cases", withExtension: "json"),
            "Falta widget_cases.json en el paquete de pruebas")
        let data = try Data(contentsOf: url)
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try XCTUnwrap(root["cases"] as? [[String: Any]])
    }

    private func date(ms: Int) -> Date { Date(timeIntervalSince1970: Double(ms) / 1000.0) }

    /// Prueba 10 de la SPEC: decodificar el archivo de ejemplo, incluida una
    /// versión desconocida, que debe mostrar E0 sin caerse. Y los mismos
    /// resultados que Dart en cada instante.
    func testSharedCasesMatchDart() throws {
        let cases = try loadCases()
        XCTAssertFalse(cases.isEmpty)
        for c in cases {
            let name = c["name"] as? String ?? "?"
            let raw: String
            if let r = c["snapshotRaw"] as? String {
                raw = r
            } else {
                let obj = try XCTUnwrap(c["snapshot"], name)
                let data = try JSONSerialization.data(withJSONObject: obj)
                raw = String(decoding: data, as: UTF8.self)
            }
            let snapshot = WidgetSnapshot.decode(raw)
            let display = resolveWidgetDisplay(
                snapshot,
                now: date(ms: try XCTUnwrap(c["nowMs"] as? Int, name)),
                hideOnLock: c["hideOnLock"] as? Bool ?? false,
                deviceLocked: c["deviceLocked"] as? Bool ?? false)
            let expected = try XCTUnwrap(c["expect"] as? [String: Any], name)
            XCTAssertEqual(display.state.rawValue, expected["state"] as? String, name)
            XCTAssertEqual(display.goalsVisible, expected["goalsVisible"] as? Bool, name)
            // V4: qué pilares del `progress` se leen y si el sueño es estimado.
            if let pillars = expected["progressPillars"] as? [String] {
                let p = snapshot.progress
                var read: [String] = []
                if p?.sleep != nil { read.append("sleep") }
                if p?.water != nil { read.append("water") }
                if p?.exercise != nil { read.append("exercise") }
                if p?.meals != nil { read.append("meals") }
                XCTAssertEqual(read, pillars, name)
                XCTAssertEqual(p?.sleep?.estimated ?? false, expected["sleepEstimated"] as? Bool, name)
            }
        }
    }

    func testUnknownVersionShowsE0() {
        let raw = #"{"v":99,"kind":"fasting","fastStartMs":1}"#
        XCTAssertEqual(WidgetSnapshot.decode(raw), .signedOut)
        XCTAssertEqual(WidgetSnapshot.decode(nil), .signedOut)
        XCTAssertEqual(WidgetSnapshot.decode("no es json"), .signedOut)
    }

    // MARK: - Prueba 11: las entradas de la línea de tiempo caen en las horas
    // de E2, E4, E7 y vencimiento de metas.

    private func fastingSnapshot() -> WidgetSnapshot {
        let t = 1_796_000_000_000
        let h = 3_600_000
        let m = 60_000
        return WidgetSnapshot(
            kind: .fasting,
            fastStart: date(ms: t),
            fastTarget: date(ms: t + 16 * h),
            windowEnd: date(ms: t + 24 * h),
            closeDay: date(ms: t + 24 * h + 30 * m),
            stale: date(ms: t + 50 * h),
            metasValidUntil: date(ms: t + 24 * h + 30 * m),
            goals: WidgetGoals(sleep: true, water: false, exercise: false, meals: false))
    }

    func testChangeDatesCoverE2E4E7AndGoalsExpiry() {
        let s = fastingSnapshot()
        let start = s.fastStart!
        let dates = s.changeDates(after: start.addingTimeInterval(3600))
        XCTAssertTrue(dates.contains(s.fastTarget!), "E2")
        XCTAssertTrue(dates.contains(s.closeDay!), "E4 y metas vencidas")
        XCTAssertTrue(dates.contains(s.stale!), "E7")
        XCTAssertEqual(dates, dates.sorted())
        XCTAssertEqual(dates.count, Set(dates).count, "sin repetidos")
    }

    func testChangeDatesSkipThePast() {
        let s = fastingSnapshot()
        let afterTarget = s.fastTarget!.addingTimeInterval(1)
        let dates = s.changeDates(after: afterTarget)
        XCTAssertFalse(dates.contains(s.fastTarget!))
    }

    func testEachChangeDateProducesTheNextState() {
        let s = fastingSnapshot()
        func state(_ d: Date) -> WidgetState {
            resolveWidgetDisplay(s, now: d, hideOnLock: false, deviceLocked: false).state
        }
        XCTAssertEqual(state(s.fastTarget!.addingTimeInterval(-1)), .e1)
        XCTAssertEqual(state(s.fastTarget!), .e2)
        XCTAssertEqual(state(s.stale!), .e7)
        let metasOff = resolveWidgetDisplay(
            s, now: s.metasValidUntil!, hideOnLock: false, deviceLocked: false)
        XCTAssertFalse(metasOff.goalsVisible)
    }

    func testHourlyDatesAreExactHoursOfFasting() {
        let s = fastingSnapshot()
        let dates = s.hourlyDates(after: s.fastStart!)
        XCTAssertEqual(dates.first, s.fastStart!.addingTimeInterval(3600))
        for d in dates {
            let hours = d.timeIntervalSince(s.fastStart!) / 3600
            XCTAssertEqual(hours, hours.rounded())
        }
        XCTAssertTrue(dates.allSatisfy { $0 < s.stale! })
    }

    func testWindowChangeDates() {
        let t = 1_796_000_000_000
        let h = 3_600_000
        let s = WidgetSnapshot(
            kind: .window,
            windowEnd: date(ms: t + 8 * h),
            closeDay: date(ms: t + 8 * h + 1_800_000),
            stale: date(ms: t + 50 * h),
            metasValidUntil: date(ms: t + 8 * h + 1_800_000),
            goals: WidgetGoals.none)
        let dates = s.changeDates(after: date(ms: t))
        XCTAssertEqual(dates.count, 3)  // fin de ventana, E4 (= metas vencidas) y E7
    }
    // MARK: - Ampliación v2 (diseño A): presentación

    func testGoalSegmentsFollowTheOrderOfHoy() {
        let g = WidgetGoals(sleep: true, water: false, exercise: true, meals: false)
        XCTAssertEqual(g.segments, [true, false, true, false])
        XCTAssertEqual(g.segments.count, WidgetGoals.total)
        XCTAssertEqual(g.segments.filter { $0 }.count, g.done)
        XCTAssertEqual(WidgetGoals.none.segments, [false, false, false, false])
    }

    func testFastBarRangeUsesEffectiveTargetAndRejectsInvertedRange() {
        let s = fastingSnapshot()
        XCTAssertEqual(s.fastBarRange, s.fastStart!...s.fastTarget!)
        var inverted = s
        inverted.fastTarget = s.fastStart!.addingTimeInterval(-60)
        XCTAssertNil(inverted.fastBarRange)
        var equal = s
        equal.fastTarget = s.fastStart
        XCTAssertNil(equal.fastBarRange)
        var noStart = s
        noStart.fastStart = nil
        XCTAssertNil(noStart.fastBarRange)
        XCTAssertNil(WidgetSnapshot(kind: .window).fastBarRange)
    }

    func testFastProgressIsClampedAndFollowsTheTarget() {
        let s = fastingSnapshot()  // meta de 16 h
        let start = s.fastStart!
        XCTAssertEqual(s.fastProgress(at: start.addingTimeInterval(-10)), 0)
        XCTAssertEqual(s.fastProgress(at: start.addingTimeInterval(8 * 3600)), 0.5, accuracy: 1e-9)
        XCTAssertEqual(s.fastProgress(at: start.addingTimeInterval(16 * 3600)), 1)
        XCTAssertEqual(s.fastProgress(at: start.addingTimeInterval(40 * 3600)), 1)
        XCTAssertEqual(WidgetSnapshot(kind: .noFast).fastProgress(at: start), 0)
    }

    func testClockPartsSplitSuffixOnlyIn12HourLocales() {
        let utc = TimeZone(identifier: "UTC")!
        // 21:16 UTC
        let midnight: TimeInterval = 1_795_996_800  // 2026-11-29 00:00 UTC
        let d = Date(timeIntervalSince1970: midnight + 21 * 3600 + 16 * 60)
        let us = widgetClockParts(d, locale: Locale(identifier: "en_US"), timeZone: utc)
        XCTAssertEqual(us, WidgetClockParts(time: "9:16", suffix: "PM"))
        let es = widgetClockParts(d, locale: Locale(identifier: "es_ES"), timeZone: utc)
        XCTAssertEqual(es, WidgetClockParts(time: "21:16", suffix: ""))
    }

    /// Contraste de la paleta: texto >= 4,5:1 y gráficos >= 3,5:1 sobre el
    /// fondo, e ícono calado >= 3,5:1 sobre su círculo relleno (README v2).
    func testPaletteContrastClaroYOscuro() {
        for (name, p) in [("claro", WidgetPaletteSpec.light), ("oscuro", WidgetPaletteSpec.dark)] {
            XCTAssertGreaterThanOrEqual(p.ink.contrast(with: p.background), 4.5, "ink \(name)")
            XCTAssertGreaterThanOrEqual(p.ink2.contrast(with: p.background), 4.5, "ink2 \(name)")
            XCTAssertGreaterThanOrEqual(p.accent.contrast(with: p.background), 3.5, "accent \(name)")
            XCTAssertEqual(p.pillars.count, 4)
            for (i, c) in p.pillars.enumerated() {
                XCTAssertGreaterThanOrEqual(c.contrast(with: p.background), 3.5, "pilar \(i) \(name)")
                XCTAssertGreaterThanOrEqual(p.onFill.contrast(with: c), 3.5, "ícono \(i) \(name)")
            }
        }
    }

    // MARK: - Ampliación V3: mediano de la pantalla de inicio

    /// CA-V3-2: qué bloques ve el mediano en cada estado (tabla de la SPEC).
    func testMediumSectionsFollowTheSpecTable() {
        // Con metas vigentes.
        let day: [(WidgetState, [MediumBlock])] = [
            (.e1, [.header, .detail, .fastBar, .goalsCount]),
            (.e2, [.header, .detail, .fastBar, .goalsCount]),
            (.e3, [.header, .detail, .goalsCount]),
            (.e4, [.header, .detail, .goalsCount]),
            (.e5, [.header, .goalsCount]),
        ]
        for (state, left) in day {
            let s = mediumSections(state: state, goalsVisible: true)
            XCTAssertEqual(s, MediumSections(left: left, right: .pillars), state.rawValue)
            XCTAssertTrue(s.isTwoColumns, state.rawValue)
        }
        // Metas vencidas (CA-9, CA-10): sin "X de 4" ni pilares; a la derecha,
        // "Toca para registrar tu día".
        let expired: [(WidgetState, [MediumBlock])] = [
            (.e1, [.header, .detail, .fastBar]),
            (.e2, [.header, .detail, .fastBar]),
            (.e3, [.header, .detail]),
            (.e4, [.header, .detail]),
            (.e5, [.header]),
        ]
        for (state, left) in expired {
            let s = mediumSections(state: state, goalsVisible: false)
            XCTAssertEqual(s, MediumSections(left: left, right: .registerHint), state.rawValue)
            XCTAssertFalse(s.left.contains(.goalsCount), state.rawValue)
        }
        // E6: "X de 4" grande y barra de 4 tramos a la izquierda, pilares a la
        // derecha; con metas vencidas, una sola columna.
        XCTAssertEqual(
            mediumSections(state: .e6, goalsVisible: true),
            MediumSections(left: [.header, .bigCount, .goalSegments], right: .pillars))
        XCTAssertEqual(
            mediumSections(state: .e6, goalsVisible: false),
            MediumSections(left: [.header], right: .none))
        // Una sola columna: sin sesión, datos vencidos y oculto.
        XCTAssertEqual(
            mediumSections(state: .e0, goalsVisible: false),
            MediumSections(left: [.header, .detail], right: .none))
        XCTAssertEqual(
            mediumSections(state: .e7, goalsVisible: false),
            MediumSections(left: [.header], right: .none))
        XCTAssertEqual(
            mediumSections(state: .hidden, goalsVisible: false),
            MediumSections(left: [.header, .detail], right: .none))
    }

    /// CA-V3-7: Oculto no muestra datos (ni cronómetro, barra, conteo, círculos
    /// ni nombres de pilar).
    func testMediumHiddenShowsNoDataBlocks() {
        let hidden = mediumSections(state: .hidden, goalsVisible: false)
        XCTAssertFalse(hidden.showsData)
        XCTAssertEqual(hidden.right, .none)
        XCTAssertFalse(hidden.isTwoColumns)
        // La resolución real con "Ocultar" y teléfono bloqueado da `hidden`.
        let d = resolveWidgetDisplay(
            fastingSnapshot(), now: date(ms: 1_796_000_000_000 + 3_600_000),
            hideOnLock: true, deviceLocked: true)
        XCTAssertEqual(d.state, .hidden)
        XCTAssertFalse(mediumSections(state: d.state, goalsVisible: d.goalsVisible).showsData)
        // Sin ocultar, el mismo instante sí muestra datos.
        let shown = resolveWidgetDisplay(
            fastingSnapshot(), now: date(ms: 1_796_000_000_000 + 3_600_000),
            hideOnLock: false, deviceLocked: true)
        XCTAssertTrue(mediumSections(state: shown.state, goalsVisible: shown.goalsVisible).showsData)
    }

    /// CA-V3-4: nombres y orden de Hoy, alineados con `goals.segments`.
    func testPillarNamesAndOrderMatchHoyAndSegments() {
        XCTAssertEqual(WidgetPillar.allCases.map { $0.name }, ["Sueño", "Agua", "Ejercicio", "Comida"])
        XCTAssertEqual(WidgetPillar.allCases.map { $0.rawValue }, [0, 1, 2, 3])
        XCTAssertEqual(WidgetPillar.allCases.count, WidgetGoals.total)
        let only: [WidgetPillar: WidgetGoals] = [
            .sleep: WidgetGoals(sleep: true, water: false, exercise: false, meals: false),
            .water: WidgetGoals(sleep: false, water: true, exercise: false, meals: false),
            .exercise: WidgetGoals(sleep: false, water: false, exercise: true, meals: false),
            .meals: WidgetGoals(sleep: false, water: false, exercise: false, meals: true),
        ]
        for pillar in WidgetPillar.allCases {
            let segments = only[pillar]!.segments
            XCTAssertEqual(segments.filter { $0 }.count, 1, pillar.name)
            XCTAssertTrue(segments[pillar.rawValue], pillar.name)
        }
    }

    /// CA-V3-3: cada pilar del mediano está cumplido si y solo si su círculo
    /// del pequeño está relleno, en las 16 combinaciones. Los dos leen
    /// `segments[pilar.rawValue]`.
    func testMediumAndSmallAgreeOnEveryGoalCombination() {
        for bits in 0..<16 {
            let g = WidgetGoals(
                sleep: bits & 1 != 0, water: bits & 2 != 0,
                exercise: bits & 4 != 0, meals: bits & 8 != 0)
            let medium = WidgetPillar.allCases.map { g.segments[$0.rawValue] }
            XCTAssertEqual(medium, [g.sleep, g.water, g.exercise, g.meals], "bits \(bits)")
            XCTAssertEqual(medium.filter { $0 }.count, g.done, "bits \(bits)")
        }
    }

    /// CA-V3-9: el valor de Analytics de cada tamaño; el mediano da
    /// `home_medium`, no `home_small`. Mismos textos que `WidgetKind` de Dart.
    func testWidgetSizeAnalyticsValuesPerFamily() {
        XCTAssertEqual(
            WidgetSize.allCases.map { $0.rawValue },
            ["lock_rect", "lock_circular", "home_small", "home_medium"])
        XCTAssertEqual(WidgetSize(family: .accessoryRectangular).rawValue, "lock_rect")
        XCTAssertEqual(WidgetSize(family: .accessoryCircular).rawValue, "lock_circular")
        XCTAssertEqual(WidgetSize(family: .systemSmall).rawValue, "home_small")
        XCTAssertEqual(WidgetSize(family: .systemMedium).rawValue, "home_medium")
        // Fondo y margen: solo los de bloqueo son "accesorio".
        XCTAssertTrue(WidgetSize(family: .accessoryRectangular).isAccessory)
        XCTAssertTrue(WidgetSize(family: .accessoryCircular).isAccessory)
        XCTAssertFalse(WidgetSize(family: .systemSmall).isAccessory)
        XCTAssertFalse(WidgetSize(family: .systemMedium).isAccessory)
    }
}

// MARK: - Ampliación V4: avance por pilar

final class WidgetProgressTests: XCTestCase {

    private func fixture(_ name: String) throws -> Any {
        let bundle = Bundle(for: WidgetProgressTests.self)
        let url = try XCTUnwrap(
            bundle.url(forResource: name, withExtension: "json"), "Falta \(name).json")
        return try JSONSerialization.jsonObject(with: Data(contentsOf: url))
    }

    private func decode(progress: String) -> WidgetSnapshot {
        WidgetSnapshot.decode(
            #"{"v":1,"kind":"noFast","metasValidUntilMs":1,"goals":{"sleep":false,"water":false,"exercise":false,"meals":false},"progress":"# + progress + "}")
    }

    private func amount(_ cur: Int, _ goal: Int, est: Bool = false) -> WidgetPillarAmount {
        WidgetPillarAmount(cur: cur, goal: goal, estimated: est)
    }

    // MARK: Prueba 1: decodificar (CA-V4-2)

    func testDecodeFullProgressAndEstimate() {
        let s = decode(progress: #"{"sleep":{"cur":480,"goal":480,"est":true},"water":{"cur":1250,"goal":2500},"exercise":{"cur":20,"goal":30},"meals":{"cur":1,"goal":2}}"#)
        XCTAssertEqual(s.progress?.sleep, amount(480, 480, est: true))
        XCTAssertEqual(s.progress?.water, amount(1250, 2500))
        XCTAssertEqual(s.progress?.exercise, amount(20, 30))
        XCTAssertEqual(s.progress?.meals, amount(1, 2))
    }

    func testMissingProgressDrawsLikeBuild100() {
        let s = WidgetSnapshot.decode(#"{"v":1,"kind":"noFast","goals":{"sleep":true,"water":false,"exercise":false,"meals":false}}"#)
        XCTAssertNil(s.progress)
        XCTAssertEqual(s.kind, .noFast)
        XCTAssertEqual(s.goals?.sleep, true)
    }

    func testInvalidPillarsAreDroppedByRealType() {
        // Tipo real, no solo conversión: true, 1.5, "480", est 1 y est "true".
        let invalid = [
            #"{"cur":true,"goal":480}"#,
            #"{"cur":1.5,"goal":480}"#,
            #"{"cur":10.0,"goal":480}"#,
            #"{"cur":10,"goal":"480"}"#,
            #"{"cur":10,"goal":true}"#,
            #"{"cur":10,"goal":480,"est":1}"#,
            #"{"cur":10,"goal":480,"est":"true"}"#,
            #"{"cur":10,"goal":480,"est":false}"#,
            #"{"cur":-1,"goal":480}"#,
            #"{"cur":10,"goal":0}"#,
            #"{"cur":10}"#,
            #""mucho""#,
        ]
        for bad in invalid {
            let s = decode(progress: #"{"sleep":"# + bad + #","water":{"cur":1250,"goal":2500}}"#)
            XCTAssertNil(s.progress?.sleep, bad)
            XCTAssertEqual(s.progress?.water, amount(1250, 2500), "los demás pilares se conservan: \(bad)")
        }
        // Un progress que no es un objeto no rompe ni da E0.
        let notObject = decode(progress: #""mucho""#)
        XCTAssertNil(notObject.progress)
        XCTAssertEqual(notObject.kind, .noFast)
        // Un 0 de verdad sí vale.
        XCTAssertEqual(WidgetPillarAmount(json: ["cur": 0, "goal": 480, "est": true]), amount(0, 480, est: true))
    }

    // MARK: Prueba 2: fracción y estilo (CA-V4-4, CA-V4-10)

    func testRingFractionRules() {
        XCTAssertEqual(ringFraction(done: true, amount: amount(30, 30)), 1)
        XCTAssertEqual(ringFraction(done: true, amount: amount(45, 30)), 1)
        XCTAssertEqual(ringFraction(done: false, amount: amount(0, 30)), 0)
        XCTAssertEqual(ringFraction(done: false, amount: amount(15, 30)), 0.5)
        // Pendiente nunca se ve lleno, aunque cur >= goal (media hora, 7 h 45).
        XCTAssertEqual(ringFraction(done: false, amount: amount(465, 450)), ringPendingCap)
        XCTAssertEqual(ringFraction(done: false, amount: amount(2450, 2450)), ringPendingCap)
        XCTAssertEqual(ringFraction(done: false, amount: amount(29, 30)), ringPendingCap)
        // Estimado sin confirmar: 8 h est. de 8 h al 90 %, nunca lleno.
        XCTAssertEqual(ringFraction(done: false, amount: amount(480, 480, est: true)), ringPendingCap)
        XCTAssertEqual(ringFraction(done: true, amount: amount(480, 480, est: true)), ringPendingCap,
                       "aunque done llegara en true, el estimado nunca se llena")
        // Sin avance utilizable: como hoy (lleno si cumplido, vacío si no).
        XCTAssertEqual(ringFraction(done: true, amount: nil), 1)
        XCTAssertEqual(ringFraction(done: false, amount: nil), 0)
    }

    /// Una sola condición para el ✓ (CA-V4-4): anillo, ✓ de la cifra y VoiceOver
    /// salen de `showsCheck`. Un estimado con `done=true` no lleva ✓.
    func testSingleCheckConditionForEstimatedWithDoneTrue() {
        let est = amount(480, 480, est: true)
        XCTAssertFalse(showsCheck(done: true, amount: est))
        XCTAssertLessThanOrEqual(ringFraction(done: true, amount: est), 0.9)
        XCTAssertFalse(ringIsFilled(done: true, amount: est))
        let spoken = pillarSpoken(.sleep, amount: est, done: true)
        XCTAssertEqual(spoken, "Sueño, estimado, 8 horas de 8 horas, sin confirmar")
        XCTAssertFalse(spoken.contains("cumplida"))
        // El resto de casos coincide con `done`.
        XCTAssertTrue(showsCheck(done: true, amount: amount(480, 480)))
        XCTAssertFalse(showsCheck(done: false, amount: amount(480, 480)))
        XCTAssertTrue(showsCheck(done: true, amount: nil))
        XCTAssertFalse(showsCheck(done: false, amount: nil))
        XCTAssertFalse(showsCheck(done: false, amount: est))
    }

    func testRingStyle() {
        XCTAssertEqual(ringStyle(done: false, amount: nil), .plain)
        XCTAssertEqual(ringStyle(done: true, amount: nil), .plain)
        XCTAssertEqual(ringStyle(done: false, amount: amount(1, 2)), .normal)
        XCTAssertEqual(ringStyle(done: true, amount: amount(2, 2)), .normal)
        XCTAssertEqual(ringStyle(done: false, amount: amount(480, 480, est: true)), .estimated)
        XCTAssertEqual(ringStyle(done: false, amount: amount(1, 2, est: false)), .normal)
    }

    /// Prueba 10: la grilla que genera Dart con las reglas de Hoy. La fracción
    /// dibujada es 1 si y solo si el ✓ es true; si es false, es <= 0,9; y con
    /// la marca el ✓ nunca es true.
    func testGridCheckIfAndOnlyIfFilled() throws {
        let root = try XCTUnwrap(try fixture("ring_cases") as? [String: Any])
        let cases = try XCTUnwrap(root["cases"] as? [[Any]])
        XCTAssertGreaterThan(cases.count, 5000)
        for c in cases {
            let pillar = try XCTUnwrap(c[0] as? String)
            let cur = try XCTUnwrap(c[1] as? Int), goal = try XCTUnwrap(c[2] as? Int)
            let est = (c[3] as? Int) == 1, done = (c[4] as? Int) == 1
            let a = amount(cur, goal, est: est)
            let f = ringFraction(done: done, amount: a)
            let label = "\(pillar) \(cur)/\(goal) est=\(est) done=\(done)"
            XCTAssertEqual(f == 1, done, label)
            XCTAssertEqual(ringIsFilled(done: done, amount: a), done, label)
            if !done { XCTAssertLessThanOrEqual(f, 0.9, label) }
            if est { XCTAssertFalse(done, label) }
        }
    }

    // MARK: Prueba 3: cifras (CA-V4-5, CA-V4-13)

    func testLitersSharedCasesMatchDart() throws {
        let cases = try XCTUnwrap(try fixture("liters_format_cases") as? [[String: Any]])
        XCTAssertFalse(cases.isEmpty)
        for c in cases {
            let ml = try XCTUnwrap(c["ml"] as? Int)
            XCTAssertEqual(formatLiters(ml: ml), c["text"] as? String, "\(ml) ml")
        }
    }

    private func figure(_ p: WidgetPillar, _ a: WidgetPillarAmount?, done: Bool = false) -> String? {
        pillarFigure(p, amount: a, done: done)?.text
    }

    func testFiguresMatchTheSpecTable() {
        XCTAssertEqual(figure(.sleep, amount(400, 480)), "6 h 40 min de 8 h")
        XCTAssertEqual(figure(.sleep, amount(480, 450), done: true), "8 h de 7,5 h")
        XCTAssertEqual(figure(.sleep, amount(465, 450)), "7 h 45 min de 7,5 h")
        XCTAssertEqual(figure(.sleep, amount(400, 450)), "6 h 40 min de 7,5 h")
        XCTAssertEqual(figure(.sleep, amount(45, 480)), "45 min de 8 h")
        XCTAssertEqual(figure(.sleep, amount(0, 480)), "0 min de 8 h")
        XCTAssertEqual(figure(.sleep, amount(480, 480, est: true)), "8 h est. de 8 h")
        XCTAssertEqual(figure(.sleep, amount(450, 450, est: true)), "7 h 30 min est. de 7,5 h")
        XCTAssertEqual(figure(.water, amount(1250, 2500)), "1,25 de 2,5 L")
        XCTAssertEqual(figure(.exercise, amount(20, 30)), "20 de 30 min")
        XCTAssertEqual(figure(.exercise, amount(0, 20)), "0 de 20 min")
        XCTAssertEqual(figure(.exercise, amount(45, 30), done: true), "45 de 30 min")
        XCTAssertEqual(figure(.exercise, amount(120, 120), done: true), "120 de 120 min")
        XCTAssertEqual(figure(.meals, amount(1, 2)), "1 de 2")
        XCTAssertEqual(figure(.meals, amount(3, 2), done: true), "3 de 2")
        XCTAssertNil(figure(.water, nil))
        XCTAssertNil(figure(.sleep, nil))
    }

    func testFigureIsSplitOnlyBeforeDe() throws {
        let f = try XCTUnwrap(pillarFigure(.sleep, amount: amount(450, 450, est: true), done: false))
        XCTAssertEqual(f.actual, "7 h 30 min est.")
        XCTAssertEqual(f.target, "7,5 h")
    }

    func testWaterRulesKeepFigureCoherentWithTheCheck() {
        // Meta de 2,45 L: 2,44 L sin ✓ se ve "2,44"; con 2,45 L y ✓, "2,45".
        XCTAssertEqual(figure(.water, amount(2440, 2450)), "2,44 de 2,45 L")
        XCTAssertEqual(figure(.water, amount(2450, 2450), done: true), "2,45 de 2,45 L")
        XCTAssertEqual(figure(.water, amount(0, 2450)), "0,0 de 2,45 L")
        // Sin ✓ y cur >= goal (suma en coma flotante): baja a meta − 0,01 L.
        XCTAssertEqual(figure(.water, amount(2450, 2450)), "2,44 de 2,45 L")
        XCTAssertEqual(figure(.water, amount(2600, 2500)), "2,49 de 2,5 L")
        // Con ✓ y cifra cortada menor que la meta: igual a la meta.
        XCTAssertEqual(figure(.water, amount(2449, 2450), done: true), "2,45 de 2,45 L")
        XCTAssertEqual(figure(.water, amount(3100, 2500), done: true), "3,1 de 2,5 L")
        // Cortada, no redondeada: 1,999 se ve 1,99.
        XCTAssertEqual(figure(.water, amount(1999, 2500)), "1,99 de 2,5 L")
        // Propiedad: sin ✓ nunca >= meta; con ✓ nunca < meta.
        for goal in [1000, 1600, 2000, 2450, 2500, 4000] {
            for cur in stride(from: 0, through: 4100, by: 10) {
                for done in [false, true] {
                    let shown = shownWaterMl(amount(cur, goal), done: done)
                    if done { XCTAssertGreaterThanOrEqual(shown, goal, "\(cur)/\(goal)") }
                    else { XCTAssertLessThan(shown, goal, "\(cur)/\(goal)") }
                }
            }
        }
    }

    func testSpokenFigureAlwaysStartsWithThePillarName() {
        func spoken(_ p: WidgetPillar, _ a: WidgetPillarAmount?, done: Bool = false) -> String {
            pillarSpoken(p, amount: a, done: done)
        }
        XCTAssertEqual(spoken(.water, amount(1250, 2500)), "Agua, 1,25 de 2,5 litros, pendiente")
        XCTAssertEqual(spoken(.exercise, amount(20, 30)), "Ejercicio, 20 de 30 minutos, pendiente")
        XCTAssertEqual(spoken(.sleep, amount(400, 480)), "Sueño, 6 horas 40 minutos de 8 horas, pendiente")
        XCTAssertEqual(spoken(.sleep, amount(480, 450), done: true), "Sueño, 8 horas de 7,5 horas, cumplida")
        XCTAssertEqual(spoken(.meals, amount(1, 2)), "Comida, 1 de 2 comidas, pendiente")
        // Singular con 1.
        XCTAssertEqual(spoken(.sleep, amount(421, 450)), "Sueño, 7 horas 1 minuto de 7,5 horas, pendiente")
        XCTAssertEqual(spoken(.sleep, amount(61, 480)), "Sueño, 1 hora 1 minuto de 8 horas, pendiente")
        XCTAssertEqual(spoken(.sleep, amount(30, 60)), "Sueño, 30 minutos de 1 hora, pendiente")
        XCTAssertEqual(spoken(.meals, amount(0, 1)), "Comida, 0 de 1 comida, pendiente")
        XCTAssertEqual(spoken(.exercise, amount(0, 1)), "Ejercicio, 0 de 1 minuto, pendiente")
        // Estimado sin confirmar (P-V4-6).
        XCTAssertEqual(spoken(.sleep, amount(450, 450, est: true)),
                       "Sueño, estimado, 7 horas 30 minutos de 7,5 horas, sin confirmar")
        XCTAssertEqual(spoken(.sleep, amount(421, 480, est: true)),
                       "Sueño, estimado, 7 horas 1 minuto de 8 horas, sin confirmar")
        // Sin cifra, como hoy.
        for p in WidgetPillar.allCases {
            XCTAssertEqual(spoken(p, nil), "\(p.name), pendiente")
            XCTAssertEqual(spoken(p, nil, done: true), "\(p.name), cumplida")
            XCTAssertTrue(spoken(p, amount(1, 2)).hasPrefix(p.name))
        }
    }

    // MARK: Prueba 4: qué estados dibujan avance (CA-V4-7)

    func testWhichStatesDrawProgress() {
        let drawing: [WidgetState] = [.e1, .e2, .e3, .e5, .e6]
        for s in drawing {
            XCTAssertTrue(drawsPillarProgress(state: s, goalsVisible: true), s.rawValue)
            XCTAssertFalse(drawsPillarProgress(state: s, goalsVisible: false), "\(s.rawValue) vencidas")
        }
        for s in [WidgetState.e0, .e4, .e7, .hidden] {
            XCTAssertFalse(drawsPillarProgress(state: s, goalsVisible: true), s.rawValue)
            XCTAssertFalse(drawsPillarProgress(state: s, goalsVisible: false), s.rawValue)
        }
    }
}
