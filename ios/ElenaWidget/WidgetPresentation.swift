// SPEC-326 (ampliación v2, diseño A) — Reglas de presentación del widget que
// no dependen de SwiftUI: tramos de metas, rango de la barra del ayuno, hora
// de cierre partida para el circular y la paleta con su contraste. Solo
// Foundation: las compilan la extensión y las pruebas Swift.

import Foundation

// MARK: - Metas por tramos

extension WidgetGoals {
    /// Las cuatro metas en el orden de Hoy: Sueño, Agua, Ejercicio, Comidas.
    /// Cada una es un tramo de la barra (rectangular, E6) o del anillo
    /// (circular, E6) y un círculo del pequeño.
    var segments: [Bool] { [sleep, water, exercise, meals] }
}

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
    /// Sueño, Agua, Ejercicio, Comidas.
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
