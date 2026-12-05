// SPEC-326 — Pruebas Swift de la lógica del widget. Leen el MISMO archivo de
// casos que la prueba Dart (`Fixtures/widget_cases.json`): si una de las dos
// lenguas cambia la regla sin la otra, una prueba falla.
//
// Se compilan junto con WidgetSnapshot.swift y WidgetDisplayLogic.swift (sin
// SwiftUI ni WidgetKit): no necesitan abrir la app.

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
}
