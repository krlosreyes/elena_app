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

// MARK: - Avance por pilar (V4)

extension WidgetPillar {
    /// Avance de este pilar dentro del snapshot.
    func amount(in progress: WidgetProgress?) -> WidgetPillarAmount? {
        progress?.amounts[rawValue]
    }
}

/// Qué estados dibujan el avance (CA-V4-7): E1, E2, E3, E5 y E6 con metas
/// vigentes. E0, E4, E7, metas vencidas y Oculto no.
func drawsPillarProgress(state: WidgetState, goalsVisible: Bool) -> Bool {
    guard goalsVisible else { return false }
    switch state {
    case .e1, .e2, .e3, .e5, .e6: return true
    case .e0, .e4, .e7, .hidden: return false
    }
}

/// Cómo se dibuja el arco de un anillo.
enum RingStyle: Equatable {
    /// Sin avance utilizable: como en el build 100 (relleno con el ícono si
    /// está cumplido; aro con el ícono si está pendiente).
    case plain
    /// Arco continuo en el color del pilar.
    case normal
    /// Sueño estimado sin confirmar: arco discontinuo y en tono suave.
    case estimated
}

/// Tope de un pilar pendiente: nunca se ve lleno (CA-V4-4).
let ringPendingCap = 0.9

/// Estilo del anillo. El estimado sin confirmar nunca se dibuja como normal.
func ringStyle(done: Bool, amount: WidgetPillarAmount?) -> RingStyle {
    guard let amount = amount else { return .plain }
    return amount.estimated ? .estimated : .normal
}

/// Única condición del ✓ (CA-V4-4): el pilar está cumplido (`done`, que sale
/// de `goals`) y su cifra no es un estimado sin confirmar. El anillo lleno, el
/// ✓ de la cifra y lo que lee VoiceOver salen todos de aquí. Dart da `done`
/// siempre `false` para un estimado; si llegara `true`, no se pinta el ✓.
func showsCheck(done: Bool, amount: WidgetPillarAmount?) -> Bool {
    done && !(amount?.estimated ?? false)
}

/// Fracción dibujada del anillo. Es 1 si y solo si se muestra el ✓
/// (`showsCheck`); si no, `cur / goal` con tope de `ringPendingCap`.
func ringFraction(done: Bool, amount: WidgetPillarAmount?) -> Double {
    if showsCheck(done: done, amount: amount) { return 1 }
    guard let amount = amount else { return 0 }
    guard amount.cur > 0 else { return 0 }
    return min(ringPendingCap, Double(amount.cur) / Double(amount.goal))
}

/// El anillo se ve lleno (relleno con ✓): la misma condición que el ✓.
func ringIsFilled(done: Bool, amount: WidgetPillarAmount?) -> Bool {
    ringFraction(done: done, amount: amount) >= 1
}

/// Dónde va el ✓ de un pilar cumplido (P-V4-4).
enum CheckPlacement: Equatable {
    /// Calado en el centro del anillo: pequeño y variante 4 del mediano.
    case center
    /// A la derecha de la cifra, con el ícono calado en el centro: variantes
    /// 1 a 3 del mediano.
    case besideFigure
}

// MARK: Cifras

/// Texto de litros con coma: 1 decimal si la cifra es exacta a 1 decimal y 2
/// si no; el tercer decimal se corta. Misma regla que `formatLitersFromMl`
/// de Dart (`liters_format.dart`), con los casos de `liters_format_cases.json`.
func formatLiters(ml: Int) -> String {
    let cl = max(ml, 0) / 10
    let whole = cl / 100
    if cl % 10 == 0 { return "\(whole),\((cl / 10) % 10)" }
    let cents = cl % 100
    return "\(whole),\(cents < 10 ? "0" : "")\(cents)"
}

/// Número con coma, hasta 2 decimales y sin ceros sobrantes ("8", "7,5").
private func trimmedDecimal(_ value: Double) -> String {
    let hundredths = Int((value * 100).rounded())
    let whole = hundredths / 100
    let frac = hundredths % 100
    if frac == 0 { return "\(whole)" }
    if frac % 10 == 0 { return "\(whole),\(frac / 10)" }
    return "\(whole),\(frac < 10 ? "0" : "")\(frac)"
}

/// Cifra de un pilar partida donde se puede partir: antes de "de" (CA-V4-11).
struct PillarFigure: Equatable {
    /// Lo que lleva ("6 h 40 min", "6 h 40 min est.", "1,25").
    var actual: String
    /// Lo que sigue a "de" ("8 h", "2,5 L").
    var target: String

    var text: String { "\(actual) de \(target)" }
}

/// Cifra visible del mediano. `nil` si no hay avance utilizable (el pilar se
/// dibuja como hoy, sin cifra). `done` es el ✓ (`goals`).
func pillarFigure(_ pillar: WidgetPillar, amount: WidgetPillarAmount?, done: Bool) -> PillarFigure? {
    guard let amount = amount else { return nil }
    switch pillar {
    case .sleep:
        let elapsed = sleepElapsedText(minutes: amount.cur)
        return PillarFigure(
            actual: amount.estimated ? "\(elapsed) est." : elapsed,
            target: "\(trimmedDecimal(Double(amount.goal) / 60)) h")
    case .water:
        return PillarFigure(
            actual: formatLiters(ml: shownWaterMl(amount, done: done)),
            target: "\(formatLiters(ml: amount.goal)) L")
    case .exercise:
        return PillarFigure(actual: "\(amount.cur)", target: "\(amount.goal) min")
    case .meals:
        return PillarFigure(actual: "\(amount.cur)", target: "\(amount.goal)")
    }
}

/// Agua que se muestra, coherente con el ✓ (CA-V4-5): sin ✓ nunca igual ni
/// mayor que la meta (baja a meta − 0,01 L); con ✓ nunca menor.
func shownWaterMl(_ amount: WidgetPillarAmount, done: Bool) -> Int {
    let cut = (amount.cur / 10) * 10
    if done { return cut < amount.goal ? amount.goal : cut }
    return amount.cur >= amount.goal ? max(amount.goal - 10, 0) : cut
}

private func sleepElapsedText(minutes: Int) -> String {
    let h = minutes / 60, m = minutes % 60
    if h > 0 && m > 0 { return "\(h) h \(m) min" }
    if h > 0 { return "\(h) h" }
    return "\(m) min"
}

// MARK: VoiceOver

private func plural(_ n: Int, _ one: String, _ many: String) -> String {
    "\(n) \(n == 1 ? one : many)"
}

private func spokenSleep(minutes: Int) -> String {
    let h = minutes / 60, m = minutes % 60
    if h > 0 && m > 0 { return "\(plural(h, "hora", "horas")) \(plural(m, "minuto", "minutos"))" }
    if h > 0 { return plural(h, "hora", "horas") }
    return plural(m, "minuto", "minutos")
}

/// Lo que lee VoiceOver de un pilar: siempre empieza por el nombre (en el
/// mediano es el único lugar donde se dice, decisión 5). Sin cifra:
/// "{pilar}, cumplida|pendiente". Estimado sin confirmar (P-V4-6):
/// "Sueño, estimado, 7 horas 30 minutos de 7,5 horas, sin confirmar".
func pillarSpoken(_ pillar: WidgetPillar, amount: WidgetPillarAmount?, done: Bool) -> String {
    let status = showsCheck(done: done, amount: amount) ? "cumplida" : "pendiente"
    guard let amount = amount else { return "\(pillar.name), \(status)" }
    switch pillar {
    case .sleep:
        let goalHours = Double(amount.goal) / 60
        let goalText: String
        if amount.goal == 60 {
            goalText = "1 hora"
        } else {
            goalText = "\(trimmedDecimal(goalHours)) horas"
        }
        let figure = "\(spokenSleep(minutes: amount.cur)) de \(goalText)"
        if amount.estimated { return "\(pillar.name), estimado, \(figure), sin confirmar" }
        return "\(pillar.name), \(figure), \(status)"
    case .water:
        let figure = "\(formatLiters(ml: shownWaterMl(amount, done: done))) de \(formatLiters(ml: amount.goal)) litros"
        return "\(pillar.name), \(figure), \(status)"
    case .exercise:
        let figure = "\(amount.cur) de \(plural(amount.goal, "minuto", "minutos"))"
        return "\(pillar.name), \(figure), \(status)"
    case .meals:
        let figure = "\(amount.cur) de \(plural(amount.goal, "comida", "comidas"))"
        return "\(pillar.name), \(figure), \(status)"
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
