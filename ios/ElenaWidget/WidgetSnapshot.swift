// SPEC-326 — Snapshot que escribe la app (Dart) y lee el widget. Solo
// Foundation: lo compilan la extensión y las pruebas Swift.
//
// El widget NO calcula nada de salud: solo compara fechas contra estos
// instantes. Contrato v1 (ver lib/src/features/home_widget/domain/
// widget_snapshot.dart y docs/adr/0001-app-group-y-contrato-widget.md).

import Foundation

struct WidgetGoals: Equatable {
    var sleep: Bool
    var water: Bool
    var exercise: Bool
    var meals: Bool

    static let total = 4
    static let none = WidgetGoals(sleep: false, water: false, exercise: false, meals: false)

    var done: Int { [sleep, water, exercise, meals].filter { $0 }.count }
}

enum WidgetSnapshotKind: String {
    case signedOut, fasting, window, closeDay, noDay, noFast
}

struct WidgetSnapshot: Equatable {
    static let supportedVersion = 1

    var kind: WidgetSnapshotKind
    var fastStart: Date?
    var fastTarget: Date?
    var windowEnd: Date?
    var closeDay: Date?
    var stale: Date?
    var metasValidUntil: Date?
    var goals: WidgetGoals?

    init(
        kind: WidgetSnapshotKind,
        fastStart: Date? = nil,
        fastTarget: Date? = nil,
        windowEnd: Date? = nil,
        closeDay: Date? = nil,
        stale: Date? = nil,
        metasValidUntil: Date? = nil,
        goals: WidgetGoals? = nil
    ) {
        self.kind = kind
        self.fastStart = fastStart
        self.fastTarget = fastTarget
        self.windowEnd = windowEnd
        self.closeDay = closeDay
        self.stale = stale
        self.metasValidUntil = metasValidUntil
        self.goals = goals
    }

    static let signedOut = WidgetSnapshot(kind: .signedOut)

    /// Lee el texto del App Group. Nada guardado, versión desconocida, tipo
    /// desconocido o texto roto → E0 (`signedOut`). Nunca se cae.
    static func decode(_ raw: String?) -> WidgetSnapshot {
        guard
            let raw = raw,
            let data = raw.data(using: .utf8),
            let object = try? JSONSerialization.jsonObject(with: data),
            let json = object as? [String: Any],
            (json["v"] as? NSNumber)?.intValue == supportedVersion,
            let kindName = json["kind"] as? String,
            let kind = WidgetSnapshotKind(rawValue: kindName)
        else { return .signedOut }

        func date(_ key: String) -> Date? {
            guard let ms = (json[key] as? NSNumber)?.doubleValue else { return nil }
            return Date(timeIntervalSince1970: ms / 1000.0)
        }

        var goals: WidgetGoals?
        if let g = json["goals"] as? [String: Any] {
            func flag(_ k: String) -> Bool { (g[k] as? NSNumber)?.boolValue ?? false }
            goals = WidgetGoals(
                sleep: flag("sleep"),
                water: flag("water"),
                exercise: flag("exercise"),
                meals: flag("meals")
            )
        }

        return WidgetSnapshot(
            kind: kind,
            fastStart: date("fastStartMs"),
            fastTarget: date("fastTargetMs"),
            windowEnd: date("windowEndMs"),
            closeDay: date("closeDayMs"),
            stale: date("staleMs"),
            metasValidUntil: date("metasValidUntilMs"),
            goals: goals
        )
    }
}
