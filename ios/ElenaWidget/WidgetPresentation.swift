// SPEC-326 (ampliación v2, diseño A y V3) — Reglas de presentación del widget
// que no dependen de SwiftUI: tramos de metas, rango de la barra del ayuno,
// hora de cierre partida para el circular, la paleta con su contraste, los
// nombres de los pilares, qué bloques muestra el mediano y el valor de
// Analytics de cada tamaño. Foundation (y WidgetKit solo para traducir la
// familia): las compilan la extensión y las pruebas Swift.

import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

// MARK: - Metas por tramos

extension WidgetGoals {
    /// Las cuatro metas en el orden de Hoy: Sueño, Agua, Ejercicio, Comida.
    /// Cada una es un tramo de la barra (rectangular, E6) o del anillo
    /// (circular, E6) y un círculo del pequeño y del mediano.
    var segments: [Bool] { [sleep, water, exercise, meals] }
}

/// Los pilares en el orden de Hoy (`goals.segments`). Los nombres son los de
/// `dashboard_pillars_row.dart` y los lee VoiceOver en el pequeño y el
/// mediano. `rawValue` es la posición en `segments`.
enum WidgetPillar: Int, CaseIterable {
    case sleep, water, exercise, meals

    var name: String {
        switch self {
        case .sleep: return "Sueño"
        case .water: return "Agua"
        case .exercise: return "Ejercicio"
        case .meals: return "Comida"
        }
    }

    var symbol: String {
        switch self {
        case .sleep: return "moon.fill"
        case .water: return "drop.fill"
        case .exercise: return "figure.run"
        case .meals: return "fork.knife"
        }
    }
}

// MARK: - Mediano (pantalla de inicio): qué bloques se ven

/// Bloques de la columna izquierda del mediano.
enum MediumBlock: Hashable {
    /// Logo y título (el estado).
    case header
    /// Segunda línea del estado: cronómetro, "Hasta las…" o texto fijo.
    case detail
    /// Barra del ayuno hacia la meta efectiva.
    case fastBar
    /// "Metas de hoy · X de 4".
    case goalsCount
    /// E6: "X de 4" en grande.
    case bigCount
    /// E6: barra de 4 tramos.
    case goalSegments
}

/// Qué va en la columna derecha del mediano.
enum MediumRight: Equatable {
    /// Una sola columna a lo ancho.
    case none
    /// Los 4 pilares con su nombre.
    case pillars
    /// Metas vencidas: "Toca para registrar tu día", sin números ni pilares.
    case registerHint
}

struct MediumSections: Equatable {
    var left: [MediumBlock]
    var right: MediumRight

    var isTwoColumns: Bool { right != .none }

    /// Bloques que muestran datos de la persona (cronómetro, barra, conteo,
    /// círculos). Oculto (CA-14) no puede tener ninguno.
    var showsData: Bool {
        right == .pillars
            || left.contains { $0 == .fastBar || $0 == .goalsCount || $0 == .bigCount || $0 == .goalSegments }
    }
}

/// Qué muestra el mediano en cada estado (tabla de la SPEC, V3). Mismos datos
/// que el pequeño: solo agrega los nombres de los pilares.
func mediumSections(state: WidgetState, goalsVisible: Bool) -> MediumSections {
    let goals: [MediumBlock] = goalsVisible ? [.goalsCount] : []
    let rightOfDay: MediumRight = goalsVisible ? .pillars : .registerHint
    switch state {
    case .hidden, .e0:
        return MediumSections(left: [.header, .detail], right: .none)
    case .e1, .e2:
        return MediumSections(left: [.header, .detail, .fastBar] + goals, right: rightOfDay)
    case .e3, .e4:
        return MediumSections(left: [.header, .detail] + goals, right: rightOfDay)
    case .e5:
        return MediumSections(left: [.header] + goals, right: rightOfDay)
    case .e6:
        if goalsVisible {
            return MediumSections(left: [.header, .bigCount, .goalSegments], right: .pillars)
        }
        return MediumSections(left: [.header], right: .none)
    case .e7:
        return MediumSections(left: [.header], right: .none)
    }
}

// MARK: - Tamaño del widget (Analytics)

/// Tamaño de widget de Elena. `rawValue` es el `widget_kind` de Analytics
/// (lista cerrada) y el `kind` de la URL `elena://hoy?src=widget&kind=…`; el
/// mismo texto que `WidgetKind.analytics` de Dart.
enum WidgetSize: String, CaseIterable {
    case lockRect = "lock_rect"
    case lockCircular = "lock_circular"
    case homeSmall = "home_small"
    case homeMedium = "home_medium"
}

#if canImport(WidgetKit)
extension WidgetSize {
    /// Las cuatro familias que ofrece el widget. Cualquier otra no existe en
    /// la galería; si llegara, se cuenta como el pequeño (como hasta la v2).
    init(family: WidgetFamily) {
        switch family {
        case .accessoryRectangular: self = .lockRect
        case .accessoryCircular: self = .lockCircular
        case .systemMedium: self = .homeMedium
        default: self = .homeSmall
        }
    }

    /// De bloqueo: iOS pone el fondo y pinta todo de un color.
    var isAccessory: Bool { self == .lockRect || self == .lockCircular }
}
#endif

// MARK: - Barra del ayuno

extension WidgetSnapshot {
    /// Rango de la barra del ayuno: de la hora de inicio a la meta efectiva
    /// con tope (`fastTarget`, la misma de Hoy). `nil` si falta un extremo o
    /// la meta no es posterior al inicio (la barra no se dibuja: un rango
    /// invertido haría caer a `ProgressView(timerInterval:)`).
    var fastBarRange: ClosedRange<Date>? {
        guard let start = fastStart, let target = fastTarget, target > start else { return nil }
        return start...target
    }

    /// Avance 0...1 en un instante. Lo usa el anillo del circular (se
    /// redibuja con la entrada de cada hora); la barra lineal avanza sola.
    func fastProgress(at now: Date) -> Double {
        guard let range = fastBarRange else { return 0 }
        let total = range.upperBound.timeIntervalSince(range.lowerBound)
        let value = now.timeIntervalSince(range.lowerBound) / total
        return min(1, max(0, value))
    }
}

// MARK: - Hora de cierre de la ventana (circular)

struct WidgetClockParts: Equatable {
    /// "9:16" (o "21:16" con reloj de 24 h).
    var time: String
    /// "PM" o "AM"; vacío con reloj de 24 h.
    var suffix: String
}

/// Parte la hora local en cifras y sufijo para que quepa en 76 pt: cifras
/// grandes arriba y "PM" en 13 pt debajo.
func widgetClockParts(
    _ date: Date, locale: Locale = .current, timeZone: TimeZone = .current
) -> WidgetClockParts {
    let f = DateFormatter()
    f.locale = locale
    f.timeZone = timeZone
    f.setLocalizedDateFormatFromTemplate("jmm")
    let text = f.string(from: date)
    // iOS 17 separa "PM" con un espacio fino no cortante (U+202F).
    let pieces = text.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    switch pieces.count {
    case 0: return WidgetClockParts(time: "", suffix: "")
    case 1: return WidgetClockParts(time: pieces[0], suffix: "")
    default: return WidgetClockParts(time: pieces[0], suffix: pieces[1])
    }
}

// MARK: - Paleta (claro y oscuro)

struct WidgetRGB: Equatable {
    let hex: Int

    var r: Double { Double((hex >> 16) & 255) / 255 }
    var g: Double { Double((hex >> 8) & 255) / 255 }
    var b: Double { Double(hex & 255) / 255 }

    /// Luminancia relativa WCAG 2.x.
    var luminance: Double {
        func lin(_ c: Double) -> Double {
            c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
    }

    /// Relación de contraste WCAG entre dos colores (1...21).
    func contrast(with other: WidgetRGB) -> Double {
        let a = luminance, b = other.luminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }
}

/// Colores del pequeño. Oscuro: tokens de `AppColors` (app_theme.dart). Claro:
/// la app no tiene tema claro; la misma familia un tono más oscuro para llegar
/// a >= 3,5:1 los gráficos y >= 4,5:1 el texto sobre blanco (docs/diseno/widget-v2).
struct WidgetPaletteSpec: Equatable {
    var background: WidgetRGB
    var ink: WidgetRGB
    var ink2: WidgetRGB
    var accent: WidgetRGB
    /// Sueño, Agua, Ejercicio, Comida.
    var pillars: [WidgetRGB]
    /// Ícono calado dentro de un círculo relleno.
    var onFill: WidgetRGB

    static let dark = WidgetPaletteSpec(
        background: WidgetRGB(hex: 0x0C1422),
        ink: WidgetRGB(hex: 0xF1F5F9),
        ink2: WidgetRGB(hex: 0xB8C4D4),
        accent: WidgetRGB(hex: 0x00C49A),
        pillars: [0x818CF8, 0x38BDF8, 0x2DD4BF, 0xFB923C].map(WidgetRGB.init),
        onFill: WidgetRGB(hex: 0x020617))

    static let light = WidgetPaletteSpec(
        background: WidgetRGB(hex: 0xFFFFFF),
        ink: WidgetRGB(hex: 0x020617),
        ink2: WidgetRGB(hex: 0x334155),
        accent: WidgetRGB(hex: 0x00866A),
        pillars: [0x4F46E5, 0x0284C7, 0x0D9488, 0xEA580C].map(WidgetRGB.init),
        onFill: WidgetRGB(hex: 0xFFFFFF))
}
