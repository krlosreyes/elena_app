// SPEC-326 — Qué muestra el widget en cada instante. Solo Foundation.
// Es la misma regla que `resolveWidgetDisplay` de Dart: los dos lados se
// prueban con ios/ElenaWidgetTests/Fixtures/widget_cases.json.

import Foundation

enum WidgetState: String {
    case e0 = "E0"   // Sin sesión
    case e1 = "E1"   // Ayunando
    case e2 = "E2"   // Meta cumplida
    case e3 = "E3"   // Ventana abierta
    case e4 = "E4"   // Día por cerrar
    case e5 = "E5"   // Sin día iniciado
    case e6 = "E6"   // Sin ayuno
    case e7 = "E7"   // Datos vencidos
    case hidden = "HIDDEN"
}

struct WidgetDisplay: Equatable {
    var state: WidgetState
    /// `true`: se muestra "X de N". `false`: "Toca para registrar tu día"
    /// (metas vencidas) o no hay línea de metas.
    var goalsVisible: Bool
}

func resolveWidgetDisplay(
    _ s: WidgetSnapshot,
    now: Date,
    hideOnLock: Bool,
    deviceLocked: Bool
) -> WidgetDisplay {
    // Oculto: manda sobre todo lo demás (CA-14).
    if hideOnLock && deviceLocked {
        return WidgetDisplay(state: .hidden, goalsVisible: false)
    }
    if s.kind == .signedOut {
        return WidgetDisplay(state: .e0, goalsVisible: false)
    }

    let hasDay = s.kind == .fasting || s.kind == .window || s.kind == .closeDay
    if hasDay, let stale = s.stale, now >= stale {
        return WidgetDisplay(state: .e7, goalsVisible: false)
    }

    var goalsVisible = false
    if s.goals != nil, let until = s.metasValidUntil, now < until {
        goalsVisible = true
    }

    let state: WidgetState
    switch s.kind {
    case .fasting:
        if let target = s.fastTarget, now >= target { state = .e2 } else { state = .e1 }
    case .window:
        if let close = s.closeDay, now >= close { state = .e4 } else { state = .e3 }
    case .closeDay:
        state = .e4
    case .noDay:
        state = .e5
    case .noFast:
        state = .e6
    case .signedOut:
        state = .e0
    }
    return WidgetDisplay(state: state, goalsVisible: goalsVisible)
}

extension WidgetSnapshot {
    /// Instantes futuros en los que el widget cambia de estado o de metas:
    /// meta del ayuno (E2), fin de la ventana, "Cierra tu día" (E4),
    /// vencimiento de las metas y datos vencidos (E7).
    func changeDates(after now: Date) -> [Date] {
        let all: [Date?] = [fastTarget, windowEnd, closeDay, metasValidUntil, stale]
        let future = all.compactMap { $0 }.filter { $0 > now }
        return Array(Set(future)).sorted()
    }

    /// Cada hora entera de ayuno (inicio + k h) entre [now] y el final de
    /// los datos vigentes: el anillo y las horas del widget circular.
    func hourlyDates(after now: Date, limit: Int = 60) -> [Date] {
        guard kind == .fasting, let start = fastStart else { return [] }
        let end = stale ?? start.addingTimeInterval(50 * 3600)
        var result: [Date] = []
        var k = 1
        while result.count < limit {
            let d = start.addingTimeInterval(Double(k) * 3600)
            if d >= end { break }
            if d > now { result.append(d) }
            k += 1
        }
        return result
    }
}
