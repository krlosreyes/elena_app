// SPEC-326 — Vistas del widget. Textos exactos de la sección 7 de la SPEC.
//
// Legibilidad 55+: estilos de texto del sistema (respetan el tamaño que la
// persona eligió en iOS), nunca menores de 15 pt (13 pt solo en las etiquetas
// del circular) y sin grises de baja opacidad. Nada depende solo del color:
// una meta cumplida es un círculo relleno y una pendiente un aro. En la
// pantalla de bloqueo iOS pinta todo en un solo color.
//
// Ampliación v2 (diseño A, docs/diseno/widget-v2): logo en los tres tamaños,
// barra del ayuno hacia la meta efectiva con tope (`fastTarget`), metas por
// forma, circular con anillo y paleta clara y oscura en el pequeño.
//
// Ampliación V3: tamaño mediano de la pantalla de inicio. Los mismos datos que
// el pequeño en dos columnas: el estado a la izquierda y los 4 pilares con su
// nombre a la derecha, con letras más grandes. Qué bloques se ven en cada
// estado lo decide `mediumSections` (WidgetPresentation.swift).

import SwiftUI
import WidgetKit

// MARK: - Textos de cada estado

enum WidgetCopy {
    static let appName = "Elena"
    static let signedOut = "Abre Elena para empezar"
    static let fasting = "Ayunando"
    /// Texto de VoiceOver. A la vista, junto al logo, va `goalReachedShort`.
    static let goalReached = "Ayuno: meta cumplida"
    static let goalReachedShort = "Meta cumplida"
    static let windowOpen = "Ventana abierta"
    static let closeDay = "Tu día sigue abierto"
    static let closeDayHint = "Toca para cerrarlo"
    static let noDay = "Toca para iniciar tu día"
    static let stale = "Toca para registrar tu día"
    static let hidden = "Desbloquea para ver tu día"
    static let goalsTitle = "Metas de hoy"
    /// Etiqueta del pequeño: con "X de 4" al lado, "Metas de hoy" no cabe.
    static let goalsShort = "Metas"
    static let until = "Hasta las"
}

/// Segunda línea de un estado.
enum WidgetDetail {
    case none
    case plain(String)
    case timer(since: Date)
    case until(Date)
}

struct WidgetLines {
    var title: String
    var detail: WidgetDetail
    /// Lo que lee VoiceOver si difiere del texto visible (E2).
    var spokenTitle: String? = nil
}

extension ElenaEntry {
    func display(deviceLocked: Bool) -> WidgetDisplay {
        resolveWidgetDisplay(snapshot, now: date, hideOnLock: hideOnLock, deviceLocked: deviceLocked)
    }

    /// Las dos líneas de estado para el rectangular y la cabecera del pequeño.
    func lines(for display: WidgetDisplay) -> WidgetLines {
        switch display.state {
        case .hidden:
            return WidgetLines(title: WidgetCopy.appName, detail: .plain(WidgetCopy.hidden))
        case .e0:
            return WidgetLines(title: WidgetCopy.appName, detail: .plain(WidgetCopy.signedOut))
        case .e1:
            return WidgetLines(
                title: WidgetCopy.fasting,
                detail: snapshot.fastStart.map { .timer(since: $0) } ?? .none)
        case .e2:
            return WidgetLines(
                title: WidgetCopy.goalReachedShort,
                detail: snapshot.fastStart.map { .timer(since: $0) } ?? .none,
                spokenTitle: WidgetCopy.goalReached)
        case .e3:
            // Entre el fin estimado de la ventana y el aviso (30 min) no se
            // muestra "Hasta las…" con una hora que ya pasó.
            if let end = snapshot.windowEnd, end > date {
                return WidgetLines(title: WidgetCopy.windowOpen, detail: .until(end))
            }
            return WidgetLines(title: WidgetCopy.windowOpen, detail: .none)
        case .e4:
            return WidgetLines(title: WidgetCopy.closeDay, detail: .plain(WidgetCopy.closeDayHint))
        case .e5:
            return WidgetLines(title: WidgetCopy.noDay, detail: .none)
        case .e6:
            // Sin línea de ayuno: solo metas.
            let g = snapshot.goals ?? .none
            if display.goalsVisible {
                return WidgetLines(
                    title: WidgetCopy.goalsTitle,
                    detail: .plain("\(g.done) de \(WidgetGoals.total)"))
            }
            return WidgetLines(title: WidgetCopy.stale, detail: .none)
        case .e7:
            return WidgetLines(title: WidgetCopy.stale, detail: .none)
        }
    }

    /// Avance que se dibuja (CA-V4-7): solo en E1, E2, E3, E5 y E6 con metas
    /// vigentes. En E0, E4, E7, metas vencidas y Oculto no hay anillos ni
    /// cifras.
    func progress(for display: WidgetDisplay) -> WidgetProgress? {
        drawsPillarProgress(state: display.state, goalsVisible: display.goalsVisible)
            ? snapshot.progress : nil
    }

    /// Texto para VoiceOver: el estado completo ("Metas de hoy, 2 de 4").
    func goalsAccessibility(for display: WidgetDisplay) -> String {
        let g = snapshot.goals ?? .none
        return "\(WidgetCopy.goalsTitle), \(g.done) de \(WidgetGoals.total)"
    }
}

// MARK: - Colores

extension Color {
    init(_ rgb: WidgetRGB) { self.init(red: rgb.r, green: rgb.g, blue: rgb.b) }
}

/// Colores del pequeño. Con color completo: la paleta clara u oscura
/// (`WidgetPaletteSpec`). Tintado (iOS 18): todo del color que ponga iOS, y
/// la forma (relleno o aro) sigue diciendo si la meta está cumplida.
struct SmallStyle {
    let ink: Color
    let ink2: Color
    let accent: Color
    let track: Color
    let background: Color
    let onFill: Color?
    private let pillars: [Color]
    let accented: Bool
    /// Texto secundario del mediano (SPEC V3): #334155 en claro y el color
    /// principal en oscuro; nunca un gris con opacidad. Tintado: el de iOS.
    let textSecondary: Color

    init(scheme: ColorScheme, renderingMode: WidgetRenderingMode) {
        let spec = scheme == .dark ? WidgetPaletteSpec.dark : WidgetPaletteSpec.light
        background = Color(spec.background)
        if renderingMode == .fullColor {
            ink = Color(spec.ink)
            ink2 = Color(spec.ink2)
            accent = Color(spec.accent)
            track = scheme == .dark ? Color.white.opacity(0.16) : Color(spec.ink).opacity(0.10)
            pillars = spec.pillars.map(Color.init)
            onFill = Color(spec.onFill)
            accented = false
            textSecondary = scheme == .dark ? Color(spec.ink) : Color(spec.ink2)
        } else {
            ink = .primary
            ink2 = .primary
            accent = .primary
            track = Color.primary.opacity(0.25)
            pillars = Array(repeating: Color.primary, count: 4)
            onFill = nil
            accented = true
            textSecondary = .primary
        }
    }

    func pillar(_ i: Int) -> Color { pillars[i] }
}

// MARK: - Piezas

struct DetailText: View {
    let detail: WidgetDetail

    var body: some View {
        switch detail {
        case .none:
            EmptyView()
        case .plain(let text):
            Text(text)
        case .timer(let since):
            // El tiempo en vivo lo cuenta el sistema: no depende de redibujados.
            Text(since, style: .timer)
                .monospacedDigit()
        case .until(let date):
            Text("\(WidgetCopy.until) \(date, style: .time)")
        }
    }
}

/// Marca de Elena (hélice-E, SPEC-326). Imagen vectorial en plantilla: iOS la
/// tiñe según el modo (claro, oscuro, tintado). Una imagen propia no toma
/// tamaño de `.font`, así que el lado sale de `ScaledMetric` y crece con el
/// texto grande. Junto a un título es decorativa (el título ya dice "Elena" o
/// el estado): VoiceOver no la lee.
struct ElenaMark: View {
    @ScaledMetric private var side: CGFloat
    private let tint: Color?
    private let decorative: Bool

    init(side: CGFloat = 24, tint: Color? = nil, decorative: Bool = false) {
        _side = ScaledMetric(wrappedValue: side, relativeTo: .subheadline)
        self.tint = tint
        self.decorative = decorative
    }

    var body: some View {
        let image = Image("ElenaMark")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
        Group {
            if let tint { image.foregroundStyle(tint) } else { image }
        }
        .accessibilityHidden(decorative)
        .accessibilityLabel(WidgetCopy.appName)
    }
}

/// Logo junto al título. Sin logo (texto grande) queda solo el título.
struct BrandHeader: View {
    let title: String
    var spokenTitle: String? = nil
    var showsLogo = true
    let logoSide: CGFloat
    var logoTint: Color? = nil
    /// Último recurso con texto muy grande: el texto se achica hasta 0,75
    /// antes de recortarse.
    var compact = false
    /// El pequeño y el rectangular usan `.subheadline`; el mediano, `.headline`.
    var font: Font = .subheadline.weight(.semibold)
    /// Líneas máximas del título. El mediano pasa `nil` salvo en el último
    /// recurso: así un título largo hace crecer la altura y `ViewThatFits`
    /// pasa a una variante menor en vez de cortarlo con "…".
    var lineLimit: Int? = 2

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            if showsLogo {
                ElenaMark(side: logoSide, tint: logoTint, decorative: true)
            }
            Text(title)
                .font(font)
                .lineLimit(lineLimit)
                .minimumScaleFactor(compact ? 0.75 : 1)
                .accessibilityLabel(spokenTitle ?? title)
        }
    }
}

/// Barra del ayuno de 0 a la meta efectiva con tope. `ProgressView(timerInterval:)`
/// avanza sola, sin que la app ni el widget se redibujen. Sin marcas de fase
/// ni horas fijas (SPEC-329). En E2 queda llena y el tiempo sigue contando.
struct FastBar: View {
    let snapshot: WidgetSnapshot
    let full: Bool
    var tint: Color? = nil
    var height: CGFloat = 8
    private static let systemHeight: CGFloat = 4.5

    var body: some View {
        if let range = snapshot.fastBarRange {
            Group {
                if full {
                    ProgressView(value: 1)
                } else {
                    ProgressView(timerInterval: range, countsDown: false) { EmptyView() }
                        currentValueLabel: { EmptyView() }
                }
            }
            .progressViewStyle(.linear)
            .tint(tint)
            // La altura del sistema crece con el texto: se fija en "large"
            // para que el estiramiento de abajo dé siempre el mismo grosor.
            .dynamicTypeSize(.large)
            // La barra del sistema mide ~4,5 pt: se estira a lo alto pedido
            // (el diseño pide 8-10 pt para que se lea a 55+).
            .frame(height: Self.systemHeight)
            .scaleEffect(x: 1, y: height / Self.systemHeight, anchor: .center)
            .frame(height: height)
            .accessibilityHidden(true)
        }
    }
}

/// Meta cumplida = círculo relleno con el ícono calado. Pendiente = aro con el
/// ícono. Se distingue por forma, no por color.
struct GoalBadge: View {
    let symbol: String
    let name: String
    let done: Bool
    let color: Color
    let pendingColor: Color
    let onFill: Color?
    var diameter: CGFloat = 26

    var body: some View {
        ZStack {
            if done {
                if let onFill {
                    Circle().fill(color)
                    icon(0.52).foregroundStyle(onFill)
                } else {
                    // Tintado: el ícono se cala para que la forma se lea con un solo color.
                    Circle().fill(color)
                        .mask {
                            ZStack {
                                Color.white
                                icon(0.52).foregroundColor(.black).blendMode(.destinationOut)
                            }
                            .compositingGroup()
                        }
                }
            } else {
                Circle().strokeBorder(pendingColor, lineWidth: 1.8)
                icon(0.48).foregroundStyle(pendingColor)
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(done ? "cumplida" : "pendiente")")
    }

    private func icon(_ ratio: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: diameter * ratio, weight: .semibold))
    }
}

/// Anillo de avance de un pilar (V4). Cumplido: círculo relleno con el color
/// del pilar y su glifo calado (el ✓ en el centro o, con cifra al lado, el
/// ícono). Pendiente: riel completo y arco continuo desde las 12, con el ícono
/// al centro. Sueño estimado sin confirmar: arco discontinuo y en tono suave.
/// Sin avance utilizable: como en el build 100 (`GoalBadge`). Se distinguen
/// por forma, no por color (P-V4-5).
struct PillarRing: View {
    let pillar: WidgetPillar
    let amount: WidgetPillarAmount?
    let done: Bool
    let style: SmallStyle
    let placement: CheckPlacement
    var diameter: CGFloat = 26

    private var lineWidth: CGFloat { max(3, (diameter * 0.12).rounded()) }

    var body: some View {
        let kind = ringStyle(done: done, amount: amount)
        Group {
            if kind == .plain {
                GoalBadge(
                    symbol: pillar.symbol, name: pillar.name, done: done,
                    color: style.pillar(pillar.rawValue), pendingColor: style.ink2,
                    onFill: style.onFill, diameter: diameter
                )
            } else {
                ring(kind)
                    .frame(width: diameter, height: diameter)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(pillarSpoken(pillar, amount: amount, done: done))
            }
        }
        .widgetAccentableIf(done)
    }

    @ViewBuilder
    private func ring(_ kind: RingStyle) -> some View {
        let fraction = ringFraction(done: done, amount: amount)
        let color = style.pillar(pillar.rawValue)
        if fraction >= 1 {
            // Lleno si y solo si cumplido.
            let glyph = placement == .center ? "checkmark" : pillar.symbol
            if let onFill = style.onFill {
                ZStack {
                    Circle().fill(color)
                    glyphImage(glyph, weight: .heavy).foregroundStyle(onFill)
                }
            } else {
                // Tintado: el glifo se cala para que se lea con un solo color.
                Circle().fill(color)
                    .mask {
                        ZStack {
                            Color.white
                            glyphImage(glyph, weight: .heavy)
                                .foregroundColor(.black).blendMode(.destinationOut)
                        }
                        .compositingGroup()
                    }
            }
        } else {
            let estimated = kind == .estimated
            // Tono suave solo con color completo; en tintado iOS pone un solo
            // color y la forma discontinua es lo que lo distingue.
            let arcColor = (estimated && !style.accented) ? color.opacity(0.5) : color
            ZStack {
                Circle().inset(by: lineWidth / 2).stroke(style.track, lineWidth: lineWidth)
                if fraction > 0 {
                    Circle().inset(by: lineWidth / 2)
                        .trim(from: 0, to: fraction)
                        .stroke(
                            arcColor,
                            style: estimated
                                ? StrokeStyle(
                                    lineWidth: lineWidth, lineCap: .butt,
                                    dash: [lineWidth * 0.9, lineWidth * 0.8])
                                : StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .widgetAccentableIf(true)
                }
                glyphImage(pillar.symbol, weight: .semibold).foregroundStyle(style.ink2)
            }
        }
    }

    private func glyphImage(_ name: String, weight: Font.Weight) -> some View {
        Image(systemName: name)
            .font(.system(size: diameter * (name == "checkmark" ? 0.5 : 0.42), weight: weight))
    }
}

/// Un anillo de avance por meta (pequeño): sin cifras, con el ✓ calado en el
/// centro cuando está cumplida (P-V4-4). Sin avance utilizable, como hoy.
struct GoalsRow: View {
    let goals: WidgetGoals
    var progress: WidgetProgress? = nil
    let style: SmallStyle

    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<4, id: \.self) { i in
                // Mismos nombres y orden que Hoy y que el mediano (V3: "Comida").
                PillarRing(
                    pillar: WidgetPillar.allCases[i],
                    amount: WidgetPillar.allCases[i].amount(in: progress),
                    done: goals.segments[i], style: style, placement: .center)
            }
        }
    }
}

/// Barra de 4 tramos, uno por meta, en el orden de Hoy.
struct GoalSegments: View {
    let goals: WidgetGoals
    var height: CGFloat = 8
    let doneColor: (Int) -> Color?
    let trackColor: Color

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<4, id: \.self) { i in
                Capsule()
                    .fill(goals.segments[i] ? (doneColor(i) ?? .primary) : trackColor)
                    .frame(height: height)
            }
        }
        .accessibilityHidden(true)
    }
}

/// "Metas" y "X de N": en una línea si caben; si no, una bajo la otra.
struct GoalsCount: View {
    let goals: WidgetGoals
    var label = WidgetCopy.goalsShort
    /// Último recurso con texto muy grande: solo "X de N".
    var countOnly = false

    var body: some View {
        if countOnly {
            Text("\(goals.done) de \(WidgetGoals.total)").font(.headline).bold()
                .lineLimit(1)
        } else {
            row
        }
    }

    private var row: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(label).font(.subheadline.weight(.medium))
                Spacer(minLength: 2)
                Text("\(goals.done) de \(WidgetGoals.total)").font(.headline).bold()
            }
            .lineLimit(1)
            VStack(alignment: .leading, spacing: 0) {
                Text(label).font(.subheadline.weight(.medium))
                Text("\(goals.done) de \(WidgetGoals.total)").font(.headline).bold()
            }
            .lineLimit(1)
        }
    }
}

extension View {
    /// Agrupa el elemento como acentuado en el modo tintado de iOS 18.
    @ViewBuilder
    func widgetAccentableIf(_ on: Bool) -> some View {
        if #available(iOS 16.0, *) {
            self.widgetAccentable(on)
        } else {
            self
        }
    }
}

// MARK: - Rectangular (pantalla de bloqueo)

struct RectangularView: View {
    let entry: ElenaEntry
    let display: WidgetDisplay

    var body: some View {
        // Texto grande: primero se quita el logo, después la barra y, como
        // último recurso, el texto se limita a "xxxLarge" y se achica.
        ViewThatFits(in: .vertical) {
            RectLayout(entry: entry, display: display, logo: true, bar: true)
            RectLayout(entry: entry, display: display, logo: false, bar: true)
            RectLayout(entry: entry, display: display, logo: false, bar: false)
            RectLayout(entry: entry, display: display, logo: false, bar: false, compact: true)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }
}

struct RectLayout: View {
    let entry: ElenaEntry
    let display: WidgetDisplay
    let logo: Bool
    let bar: Bool
    var compact = false

    @ScaledMetric(relativeTo: .title2) private var timerSize: CGFloat = 22
    @ScaledMetric(relativeTo: .title2) private var bigSize: CGFloat = 24

    private var goals: WidgetGoals { entry.snapshot.goals ?? .none }

    var body: some View {
        let lines = entry.lines(for: display)
        VStack(alignment: .leading, spacing: 2) {
            BrandHeader(
                title: lines.title, spokenTitle: lines.spokenTitle, showsLogo: logo,
                logoSide: 15, compact: compact)
            body(for: lines, bar: bar)
        }
    }

    @ViewBuilder
    private func body(for lines: WidgetLines, bar: Bool) -> some View {
        switch display.state {
        case .e1, .e2:
            let reached = display.state == .e2
            DetailText(detail: lines.detail)
                .font(.system(size: timerSize, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if bar {
                HStack(spacing: 4) {
                    FastBar(snapshot: entry.snapshot, full: reached, tint: .primary, height: 8)
                    if reached {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14, weight: .bold))
                            .accessibilityHidden(true)
                    }
                }
            }
        case .e3:
            DetailText(detail: lines.detail)
                .font(.headline)
                .lineLimit(compact ? 1 : 2)
                .minimumScaleFactor(compact ? 0.85 : 1)
            if display.goalsVisible {
                if compact {
                    // Último recurso: solo "3 de 4" (VoiceOver lee "Metas de hoy, 3 de 4").
                    Text("\(goals.done) de \(WidgetGoals.total)").font(.headline).bold()
                        .lineLimit(1)
                        .accessibilityLabel(entry.goalsAccessibility(for: display))
                } else {
                    goalsLine
                }
            }
        case .e6 where display.goalsVisible:
            Text("\(goals.done) de \(WidgetGoals.total)")
                .font(.system(size: bigSize, weight: .bold))
                .lineLimit(1)
            if bar {
                GoalSegments(goals: goals, doneColor: { _ in nil }, trackColor: Color.primary.opacity(0.3))
            }
        default:
            DetailText(detail: lines.detail)
                .font(.subheadline)
                .lineLimit(2)
                .minimumScaleFactor(compact ? 0.75 : 1)
        }
    }

    /// "Metas de hoy" y "3 de 4" en una línea; si no caben, una bajo la otra
    /// (sin achicar el texto: el mínimo es 15 pt). El margen derecho evita que
    /// el "3 de 4" quede pegado al borde.
    private var goalsLine: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(WidgetCopy.goalsTitle).font(.subheadline)
                Spacer(minLength: 2)
                Text("\(goals.done) de \(WidgetGoals.total)").font(.headline).bold()
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(WidgetCopy.goalsTitle).font(.subheadline)
                Text("\(goals.done) de \(WidgetGoals.total)").font(.headline).bold()
            }
        }
        .lineLimit(1)
        .padding(.trailing, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(entry.goalsAccessibility(for: display))
    }
}

// MARK: - Circular (pantalla de bloqueo)

/// Anillo abierto de 300° (la abertura queda abajo, donde va la marca). Los
/// tramos se dibujan con `trim` desde el punto de las 7 en punto.
struct OpenRing: View {
    static let span: Double = 300
    static let lineWidth: CGFloat = 6

    /// Tramos como fracciones del círculo completo: (inicio, fin).
    let arcs: [(from: Double, to: Double)]
    /// Riel de fondo; por defecto, el anillo abierto completo.
    var track: [(from: Double, to: Double)] = [(0, span / 360)]

    var body: some View {
        ZStack {
            ForEach(0..<track.count, id: \.self) { i in
                arc(track[i].from, track[i].to, Color.primary.opacity(0.3))
            }
            ForEach(0..<arcs.count, id: \.self) { i in
                arc(arcs[i].from, arcs[i].to, .primary)
            }
        }
        .padding(Self.lineWidth)
        .accessibilityHidden(true)
    }

    private func arc(_ from: Double, _ to: Double, _ color: Color) -> some View {
        Circle()
            .trim(from: from, to: max(from, to))
            .rotation(.degrees(120))
            .stroke(color, style: StrokeStyle(lineWidth: Self.lineWidth, lineCap: .round))
    }

    /// Un solo tramo de 0 a `p` (0...1).
    static func progress(_ p: Double) -> [(from: Double, to: Double)] {
        p > 0 ? [(0, span / 360 * min(1, p))] : []
    }

    /// Cuatro tramos, uno por meta; solo los cumplidos se pintan.
    static func segments(_ goals: [Bool]) -> [(from: Double, to: Double)] {
        let gap = 10.0
        let seg = (span - gap * 3) / 4
        return goals.enumerated().compactMap { i, done in
            guard done else { return nil }
            let a = Double(i) * (seg + gap)
            return (a / 360, (a + seg) / 360)
        }
    }

    /// Los cuatro tramos de fondo (riel) de la vista de metas.
    static var segmentTracks: [(from: Double, to: Double)] {
        segments([true, true, true, true])
    }
}

struct CircularView: View {
    let entry: ElenaEntry
    let display: WidgetDisplay

    @ScaledMetric(relativeTo: .title2) private var bigSize: CGFloat = 24

    private var goals: WidgetGoals { entry.snapshot.goals ?? .none }

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            switch display.state {
            case .e1, .e2:
                fastRing
            case .e3:
                windowClose
            case .e4:
                VStack(spacing: 3) {
                    Image(systemName: "moon.fill").font(.title3)
                        .accessibilityLabel(WidgetCopy.closeDay)
                    ElenaMark(side: 14, decorative: true)
                }
            case .e6 where display.goalsVisible:
                goalsRing
            default:
                ElenaMark(side: 26)
            }
        }
    }

    private var elapsedHours: Int {
        guard let start = entry.snapshot.fastStart else { return 0 }
        return max(0, Int(entry.date.timeIntervalSince(start) / 3600))
    }

    // E1 y E2: anillo hacia la meta, horas al centro y la marca en la abertura.
    private var fastRing: some View {
        let reached = display.state == .e2
        let progress = reached ? 1 : entry.snapshot.fastProgress(at: entry.date)
        return ZStack {
            OpenRing(arcs: OpenRing.progress(progress))
            VStack(spacing: 0) {
                if reached {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .heavy))
                        .accessibilityHidden(true)
                }
                Text("\(elapsedHours)")
                    .font(.system(size: bigSize, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .offset(y: reached ? -3 : -5)
            ElenaMark(side: 14, decorative: true).offset(y: 28)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(reached ? WidgetCopy.goalReached : WidgetCopy.fasting)
        .accessibilityValue("\(elapsedHours) horas")
    }

    // E3: hora de cierre de la ventana, partida para que quepa.
    @ViewBuilder
    private var windowClose: some View {
        if let end = entry.snapshot.windowEnd, end > entry.date {
            let parts = widgetClockParts(end)
            VStack(spacing: 0) {
                Image(systemName: "fork.knife").font(.system(size: 14, weight: .semibold))
                Text(parts.time)
                    .font(.system(size: bigSize * 0.8, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if !parts.suffix.isEmpty {
                    Text(parts.suffix).font(.system(size: 13, weight: .semibold))
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(WidgetCopy.windowOpen), \(WidgetCopy.until) \(parts.time) \(parts.suffix)")
        } else {
            Image(systemName: "fork.knife").font(.title2)
                .accessibilityLabel(WidgetCopy.windowOpen)
        }
    }

    // E6: un tramo del anillo por meta y "X de 4".
    private var goalsRing: some View {
        ZStack {
            OpenRing(arcs: OpenRing.segments(goals.segments), track: OpenRing.segmentTracks)
            VStack(spacing: 0) {
                Text("\(goals.done)")
                    .font(.system(size: bigSize * 0.92, weight: .bold))
                    .lineLimit(1)
                Text("de \(WidgetGoals.total)")
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
            }
            .offset(y: -5)
            ElenaMark(side: 14, decorative: true).offset(y: 28)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(entry.goalsAccessibility(for: display))
    }
}

// MARK: - Pequeño (pantalla de inicio y StandBy)

struct SmallView: View {
    let entry: ElenaEntry
    let display: WidgetDisplay

    var body: some View {
        // Texto grande: primero se quita el logo, después los círculos y la
        // barra; el estado y "X de 4" se ven siempre. Último recurso: texto
        // limitado a "xxxLarge" y que se achica.
        ViewThatFits(in: .vertical) {
            SmallLayout(entry: entry, display: display, logo: true, circles: true, bar: true)
            SmallLayout(entry: entry, display: display, logo: false, circles: true, bar: true)
            SmallLayout(entry: entry, display: display, logo: false, circles: false, bar: true)
            SmallLayout(entry: entry, display: display, logo: false, circles: false, bar: false)
            SmallLayout(
                entry: entry, display: display, logo: false, circles: false, bar: false,
                compact: true
            )
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct SmallLayout: View {
    let entry: ElenaEntry
    let display: WidgetDisplay
    let logo: Bool
    let circles: Bool
    let bar: Bool
    var compact = false

    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var renderingMode
    @ScaledMetric(relativeTo: .title2) private var timerSize: CGFloat = 26
    @ScaledMetric(relativeTo: .title) private var bigSize: CGFloat = 30

    private var style: SmallStyle { SmallStyle(scheme: scheme, renderingMode: renderingMode) }
    private var goals: WidgetGoals { entry.snapshot.goals ?? .none }

    private var showsGoalsBlock: Bool {
        switch display.state {
        case .e0, .e7, .hidden, .e6: return false
        default: return true
        }
    }

    var body: some View {
        let lines = entry.lines(for: display)
        VStack(alignment: .leading, spacing: 0) {
            BrandHeader(
                title: lines.title, spokenTitle: lines.spokenTitle, showsLogo: logo,
                logoSide: 18, logoTint: style.accent, compact: compact)
                .widgetAccentableIf(true)
            middle(lines, bar: bar).padding(.top, 4)
            Spacer(minLength: 0)
            footer(circles: circles)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(style.ink)
    }

    /// Entre el título y las metas: tiempo y barra, hora de cierre o "X de 4".
    @ViewBuilder
    private func middle(_ lines: WidgetLines, bar: Bool) -> some View {
        switch display.state {
        case .e1, .e2:
            let reached = display.state == .e2
            VStack(alignment: .leading, spacing: 5) {
                DetailText(detail: lines.detail)
                    .font(.system(size: timerSize, weight: .semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if bar {
                    HStack(spacing: 4) {
                        FastBar(
                            snapshot: entry.snapshot, full: reached, tint: style.accent,
                            height: 10
                        )
                        .widgetAccentableIf(true)
                        if reached {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(style.accent)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
            .accessibilityElement(children: .combine)
        case .e3:
            if case .until(let end) = lines.detail {
                VStack(alignment: .leading, spacing: 0) {
                    Text(WidgetCopy.until).font(.subheadline)
                    Text(end, style: .time)
                        .font(.system(size: timerSize, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .accessibilityElement(children: .combine)
            }
        case .e6 where display.goalsVisible:
            VStack(alignment: .leading, spacing: 6) {
                Text("\(goals.done) de \(WidgetGoals.total)")
                    .font(.system(size: bigSize, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if bar {
                    GoalSegments(
                        goals: goals, height: 10, doneColor: { style.pillar($0) },
                        trackColor: style.track)
                        .widgetAccentableIf(true)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(entry.goalsAccessibility(for: display))
        default:
            DetailText(detail: lines.detail)
                .font(.subheadline)
                .lineLimit(compact ? 2 : 3)
                .minimumScaleFactor(compact ? 0.75 : 1)
        }
    }

    /// "Metas · X de 4" con los cuatro círculos. En E6 el número grande ya
    /// está arriba: solo los círculos. Metas vencidas: sin números.
    @ViewBuilder
    private func footer(circles: Bool) -> some View {
        if display.state == .e6 {
            if display.goalsVisible && circles {
                GoalsRow(goals: goals, progress: entry.progress(for: display), style: style)
                    .accessibilityElement(children: .contain)
            } else if !display.goalsVisible {
                Text(WidgetCopy.stale).font(.subheadline).lineLimit(2)
            }
        } else if showsGoalsBlock {
            if display.goalsVisible {
                VStack(alignment: .leading, spacing: 3) {
                    GoalsCount(goals: goals, countOnly: compact)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(entry.goalsAccessibility(for: display))
                    if circles {
                        GoalsRow(goals: goals, progress: entry.progress(for: display), style: style)
                            .accessibilityElement(children: .contain)
                    }
                }
            } else {
                // Metas vencidas: sin números.
                Text(WidgetCopy.stale).font(.subheadline)
            }
        }
    }
}

// MARK: - Mediano (pantalla de inicio)

/// Los 4 pilares del mediano: cada uno con su anillo (ícono dentro) y su cifra
/// al lado, sin el nombre (decisión 5; VoiceOver lo lee), o solo los 4 anillos
/// en fila, sin cifras (último recurso, como en el pequeño).
struct MediumPillars: View {
    enum Mode { case figures, rings }

    let goals: WidgetGoals
    let progress: WidgetProgress?
    let style: SmallStyle
    let mode: Mode

    var body: some View {
        // Sin ninguna cifra utilizable (datos del build 100): los anillos en
        // fila, como el pequeño.
        if mode == .rings || progress?.amounts.contains(where: { $0 != nil }) != true {
            GoalsRow(goals: goals, progress: progress, style: style)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(WidgetPillar.allCases, id: \.self) { row($0) }
            }
        }
    }

    /// Anillo y cifra. Los 4 usan la misma variante: nunca se mezclan filas con
    /// cifra y filas sin cifra salvo el sueño sin ningún dato (anillo vacío).
    private func row(_ pillar: WidgetPillar) -> some View {
        let amount = pillar.amount(in: progress)
        let done = goals.segments[pillar.rawValue]
        return HStack(spacing: 6) {
            PillarRing(
                pillar: pillar, amount: amount, done: done, style: style,
                placement: .besideFigure, diameter: 24)
            if let figure = pillarFigure(pillar, amount: amount, done: done) {
                PillarFigureText(
                    figure: figure, done: showsCheck(done: done, amount: amount))
                    .accessibilityHidden(true)
            }
        }
    }
}

/// Cifra de un pilar a 15 pt o más desde Large. Cabe en una línea; si no, se
/// parte solo antes de "de"; si ni así cabe, ocupa un alto imposible para que
/// el `ViewThatFits(in: .vertical)` de afuera pase a la siguiente variante en
/// vez de cortar un número o una unidad. El ✓ de un pilar cumplido va al final
/// de la cifra (al final de la segunda línea si se parte) y nunca solo.
struct PillarFigureText: View {
    let figure: PillarFigure
    let done: Bool

    private var font: Font { .subheadline.weight(.semibold) }

    private func line(_ text: String, check: Bool) -> some View {
        HStack(spacing: 4) {
            Text(text).font(font).lineLimit(1).fixedSize(horizontal: true, vertical: false)
            if check {
                Image(systemName: "checkmark").font(font.weight(.heavy))
            }
        }
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            line(figure.text, check: done)
            VStack(alignment: .leading, spacing: 0) {
                line(figure.actual, check: false)
                line("de \(figure.target)", check: done)
            }
            Color.clear.frame(width: 1, height: 10_000)
        }
    }
}

/// "Metas de hoy" y "X de 4": en una línea; si no caben, "Metas"; si
/// tampoco, una bajo la otra. Nunca se montan y nada baja de 15 pt.
struct MediumGoalsCount: View {
    let goals: WidgetGoals
    let labelColor: Color
    /// Último recurso con texto muy grande: solo "X de 4".
    var countOnly = false

    private var count: some View {
        Text("\(goals.done) de \(WidgetGoals.total)").font(.headline).bold()
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.subheadline.weight(.medium)).foregroundStyle(labelColor)
    }

    var body: some View {
        if countOnly {
            count.lineLimit(1)
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    label(WidgetCopy.goalsTitle)
                    Spacer(minLength: 2)
                    count
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    label(WidgetCopy.goalsShort)
                    Spacer(minLength: 2)
                    count
                }
                VStack(alignment: .leading, spacing: 0) {
                    label(WidgetCopy.goalsTitle)
                    count
                }
            }
            .lineLimit(1)
        }
    }
}

struct MediumView: View {
    let entry: ElenaEntry
    let display: WidgetDisplay

    var body: some View {
        // Texto grande, de más a menos (V4, sin nombres de pilar): completo,
        // sin logo, sin barra del ayuno y, como último recurso, los 4 anillos
        // en fila, sin cifras, con "X de 4" visible y el texto limitado a
        // "xxxLarge".
        ViewThatFits(in: .vertical) {
            MediumLayout(entry: entry, display: display, logo: true, bar: true, pillars: .figures)
            MediumLayout(entry: entry, display: display, logo: false, bar: true, pillars: .figures)
            MediumLayout(entry: entry, display: display, logo: false, bar: false, pillars: .figures)
            MediumLayout(
                entry: entry, display: display, logo: false, bar: false, pillars: .rings,
                compact: true
            )
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// Dos columnas del mediano con cifras: [izquierda, línea, derecha]. La
/// derecha toma su ancho natural (hasta lo que deje el mínimo de la izquierda)
/// y la izquierda el resto. No usa `GeometryReader`: así el `ViewThatFits`
/// de afuera sigue midiendo la altura real de cada variante.
struct MediumColumns: Layout {
    var minLeft: CGFloat = 100
    var gap: CGFloat = 8

    private var dividerWidth: CGFloat { 1 + 2 * gap }

    private func widths(_ width: CGFloat?, _ subviews: Subviews) -> (left: CGFloat, right: CGFloat) {
        let rightIdeal = subviews[2].sizeThatFits(.unspecified).width
        guard let width else {
            return (subviews[0].sizeThatFits(.unspecified).width, rightIdeal)
        }
        let right = min(rightIdeal, max(width - minLeft - dividerWidth, 0))
        return (max(width - dividerWidth - right, 0), right)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = widths(proposal.width, subviews)
        let left = subviews[0].sizeThatFits(ProposedViewSize(width: w.left, height: proposal.height))
        let right = subviews[2].sizeThatFits(ProposedViewSize(width: w.right, height: proposal.height))
        return CGSize(width: w.left + dividerWidth + w.right, height: max(left.height, right.height))
    }

    func placeSubviews(
        in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) {
        let w = widths(bounds.width, subviews)
        subviews[0].place(
            at: bounds.origin, anchor: .topLeading,
            proposal: ProposedViewSize(width: w.left, height: bounds.height))
        subviews[1].place(
            at: CGPoint(x: bounds.minX + w.left + gap, y: bounds.minY), anchor: .topLeading,
            proposal: ProposedViewSize(width: 1, height: bounds.height))
        subviews[2].place(
            at: CGPoint(x: bounds.minX + w.left + dividerWidth, y: bounds.minY), anchor: .topLeading,
            proposal: ProposedViewSize(width: w.right, height: bounds.height))
    }
}

struct MediumLayout: View {
    let entry: ElenaEntry
    let display: WidgetDisplay
    let logo: Bool
    let bar: Bool
    let pillars: MediumPillars.Mode
    var compact = false

    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var renderingMode
    @ScaledMetric(relativeTo: .title2) private var timerSize: CGFloat = 34
    @ScaledMetric(relativeTo: .title) private var bigSize: CGFloat = 34

    private var style: SmallStyle { SmallStyle(scheme: scheme, renderingMode: renderingMode) }
    private var goals: WidgetGoals { entry.snapshot.goals ?? .none }
    /// Los pilares llevan cifra (variantes 1 a 3 con avance utilizable).
    private var figuresWide: Bool {
        pillars == .figures
            && entry.progress(for: display)?.amounts.contains(where: { $0 != nil }) == true
    }

    var body: some View {
        let sections = mediumSections(state: display.state, goalsVisible: display.goalsVisible)
        let lines = entry.lines(for: display)
        Group {
            if figuresWide {
                // Con cifras, la columna de pilares pide lo que necesita y la
                // izquierda cede el resto hasta un mínimo: la cifra no baja de
                // 15 pt y solo se parte antes de "de".
                MediumColumns {
                    leftColumn(sections.left, lines)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    Rectangle()
                        .fill(style.track)
                        .frame(width: 1)
                        .accessibilityHidden(true)
                    rightColumn(sections.right)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            } else {
                HStack(alignment: .top, spacing: 0) {
                    leftColumn(sections.left, lines)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    if sections.isTwoColumns {
                        // Línea decorativa entre las dos columnas.
                        Rectangle()
                            .fill(style.track)
                            .frame(width: 1)
                            .padding(.horizontal, 10)
                            .accessibilityHidden(true)
                        rightColumn(sections.right)
                            .frame(
                                maxWidth: .infinity, maxHeight: .infinity,
                                alignment: pillars == .rings ? .leading : .topLeading)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(style.ink)
    }

    // El estado (título, tiempo y barra) se lee de corrido, y después "Metas
    // de hoy, X de 4"; los pilares, uno por uno.
    private func leftColumn(_ blocks: [MediumBlock], _ lines: WidgetLines) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                if blocks.contains(.header) {
                    BrandHeader(
                        title: lines.title, spokenTitle: lines.spokenTitle, showsLogo: logo,
                        logoSide: 20, logoTint: style.accent, compact: compact,
                        font: .headline, lineLimit: compact ? 2 : nil
                    )
                    .widgetAccentableIf(true)
                }
                if blocks.contains(.detail) { detail(lines) }
                if blocks.contains(.bigCount) {
                    Text("\(goals.done) de \(WidgetGoals.total)")
                        .font(.system(size: bigSize, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                if bar && blocks.contains(.fastBar) { fastBar }
                if bar && blocks.contains(.goalSegments) {
                    GoalSegments(
                        goals: goals, height: 10, doneColor: { style.pillar($0) },
                        trackColor: style.track
                    )
                    .widgetAccentableIf(true)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            if blocks.contains(.goalsCount) {
                MediumGoalsCount(goals: goals, labelColor: style.textSecondary, countOnly: compact)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(entry.goalsAccessibility(for: display))
            }
        }
    }

    @ViewBuilder
    private func detail(_ lines: WidgetLines) -> some View {
        switch display.state {
        case .e1, .e2:
            DetailText(detail: lines.detail)
                .font(.system(size: timerSize, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .e3:
            if case .until(let end) = lines.detail {
                VStack(alignment: .leading, spacing: 0) {
                    Text(WidgetCopy.until)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(style.textSecondary)
                    Text(end, style: .time)
                        .font(.system(size: timerSize, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .accessibilityElement(children: .combine)
            }
        default:
            DetailText(detail: lines.detail)
                .font(.body)
                .lineLimit(compact ? 2 : nil)
                .minimumScaleFactor(compact ? 0.75 : 1)
        }
    }

    private var fastBar: some View {
        let reached = display.state == .e2
        return HStack(spacing: 4) {
            FastBar(snapshot: entry.snapshot, full: reached, tint: style.accent, height: 10)
                .widgetAccentableIf(true)
            if reached {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(style.accent)
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder
    private func rightColumn(_ right: MediumRight) -> some View {
        switch right {
        case .pillars:
            MediumPillars(
                goals: goals, progress: entry.progress(for: display), style: style, mode: pillars)
                .accessibilityElement(children: .contain)
        case .registerHint:
            // Metas vencidas: sin números ni pilares.
            Text(WidgetCopy.stale)
                .font(.body)
                .lineLimit(compact ? 3 : nil)
        case .none:
            EmptyView()
        }
    }
}

// MARK: - Vista de entrada

struct ElenaWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.redactionReasons) private var redactionReasons
    let entry: ElenaEntry

    var body: some View {
        ElenaWidgetContent(
            entry: entry, family: family, deviceLocked: redactionReasons.contains(.privacy))
    }
}

/// El contenido, con la familia y el bloqueo como parámetros (el entorno de
/// WidgetKit no se puede fijar a mano: así se prueba y se captura).
struct ElenaWidgetContent: View {
    let entry: ElenaEntry
    let family: WidgetFamily
    let deviceLocked: Bool

    /// Con el teléfono bloqueado iOS aplica `.privacy`. Solo cuenta si la
    /// persona activó "Ocultar mis datos" (decisión 7: por defecto no).
    private var display: WidgetDisplay {
        entry.display(deviceLocked: deviceLocked)
    }

    var body: some View {
        content
            // Desactivado, no se marca nada como sensible para que iOS no
            // oculte los datos por su cuenta (CA-14).
            // El texto "Desbloquea para ver tu día" no es sensible: si lo fuera,
            // iOS lo taparía también.
            .privacySensitive(entry.hideOnLock && display.state != .hidden)
            .widgetURL(deepLink)
            // Los de inicio (pequeño y mediano) llevan fondo y margen propios;
            // los de bloqueo los pone iOS.
            .elenaWidgetBackground(isAccessory: WidgetSize(family: family).isAccessory)
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryRectangular:
            RectangularView(entry: entry, display: display)
        case .accessoryCircular:
            // 76 pt fijos: el texto no crece más de "xLarge" (24 pt en negrita
            // ya es grande) para no montarse con el anillo y la marca.
            CircularView(entry: entry, display: display)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
        case .systemMedium:
            MediumView(entry: entry, display: display)
        default:
            SmallView(entry: entry, display: display)
        }
    }

    /// Abre Elena en Hoy. `kind` es la lista cerrada de Analytics.
    private var deepLink: URL? {
        let kind = WidgetSize(family: family).rawValue
        return URL(string: "elena://hoy?src=widget&kind=\(kind)")
    }
}

/// Fondo del contenedor. En la pantalla de bloqueo iOS pone el suyo. En el
/// pequeño y el mediano: `bgSurface` en oscuro y blanco en claro (la app no tiene tema
/// claro); en el modo tintado, iOS reemplaza el fondo.
struct ElenaBackground: ViewModifier {
    let isAccessory: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var fill: Color {
        if isAccessory { return .clear }
        return SmallStyle(scheme: scheme, renderingMode: renderingMode).background
    }

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(for: .widget) { fill }
        } else if isAccessory {
            content
        } else {
            content.padding().background(fill)
        }
    }
}

extension View {
    func elenaWidgetBackground(isAccessory: Bool) -> some View {
        modifier(ElenaBackground(isAccessory: isAccessory))
    }
}
