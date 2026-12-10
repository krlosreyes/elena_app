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

/// Avance de un pilar (V4): enteros en minutos (sueño y ejercicio), ml (agua)
/// o conteo (comidas). Solo dibuja el anillo y la cifra; el ✓ sale de
/// `WidgetGoals`.
struct WidgetPillarAmount: Equatable {
    var cur: Int
    var goal: Int
    /// Solo sueño: el estimado del horario del perfil sin confirmar.
    var estimated: Bool = false

    /// Lee un pilar mirando el TIPO real del valor (CA-V4-2): `cur` y `goal`
    /// valen solo si son números enteros (ni booleanos ni decimales ni
    /// texto), `cur >= 0` y `goal > 0`; `est` vale solo si es el booleano
    /// `true`. Cualquier otra cosa devuelve `nil` (ese pilar se dibuja como en
    /// el build 100).
    init?(json: Any?) {
        guard let dict = json as? [String: Any] else { return nil }

        func integer(_ key: String) -> Int? {
            guard let n = dict[key] as? NSNumber else { return nil }
            // `as? NSNumber` también acepta `true` (1) y 1.5 (1): no basta.
            if CFGetTypeID(n) == CFBooleanGetTypeID() { return nil }
            if n.objCType.pointee == 0x64 || n.objCType.pointee == 0x66 { return nil } // d, f
            return n.intValue
        }

        guard let cur = integer("cur"), let goal = integer("goal"), cur >= 0, goal > 0
        else { return nil }
        var estimated = false
        if let raw = dict["est"] {
            guard let n = raw as? NSNumber, CFGetTypeID(n) == CFBooleanGetTypeID(), n.boolValue
            else { return nil }
            estimated = true
        }
        self.cur = cur
        self.goal = goal
        self.estimated = estimated
    }

    init(cur: Int, goal: Int, estimated: Bool = false) {
        self.cur = cur
        self.goal = goal
        self.estimated = estimated
    }
}

/// Avance de los 4 pilares. Cada uno es opcional: si falta o no es válido, ese
/// pilar se dibuja como en el build 100.
struct WidgetProgress: Equatable {
    var sleep: WidgetPillarAmount?
    var water: WidgetPillarAmount?
    var exercise: WidgetPillarAmount?
    var meals: WidgetPillarAmount?

    static let none = WidgetProgress()

    init(
        sleep: WidgetPillarAmount? = nil, water: WidgetPillarAmount? = nil,
        exercise: WidgetPillarAmount? = nil, meals: WidgetPillarAmount? = nil
    ) {
        self.sleep = sleep
        self.water = water
        self.exercise = exercise
        self.meals = meals
    }

    /// `nil` si no es un objeto o si ningún pilar es válido.
    init?(json: Any?) {
        guard let dict = json as? [String: Any] else { return nil }
        let p = WidgetProgress(
            sleep: WidgetPillarAmount(json: dict["sleep"]),
            water: WidgetPillarAmount(json: dict["water"]),
            exercise: WidgetPillarAmount(json: dict["exercise"]),
            meals: WidgetPillarAmount(json: dict["meals"]))
        if p == .none { return nil }
        self = p
    }

    /// Los 4 avances en el orden de Hoy (`WidgetGoals.segments`).
    var amounts: [WidgetPillarAmount?] { [sleep, water, exercise, meals] }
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
    var progress: WidgetProgress?

    init(
        kind: WidgetSnapshotKind,
        fastStart: Date? = nil,
        fastTarget: Date? = nil,
        windowEnd: Date? = nil,
        closeDay: Date? = nil,
        stale: Date? = nil,
        metasValidUntil: Date? = nil,
        goals: WidgetGoals? = nil,
        progress: WidgetProgress? = nil
    ) {
        self.kind = kind
        self.fastStart = fastStart
        self.fastTarget = fastTarget
        self.windowEnd = windowEnd
        self.closeDay = closeDay
        self.stale = stale
        self.metasValidUntil = metasValidUntil
        self.goals = goals
        self.progress = progress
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
            goals: goals,
            progress: WidgetProgress(json: json["progress"])
        )
    }
}
