// SPEC-326 — Vistas del widget. Textos exactos de la sección 7 de la SPEC.
//
// Legibilidad 55+: estilos de texto del sistema (respetan el tamaño que la
// persona eligió en iOS), nunca menores de 13 pt (`.footnote` es el mínimo)
// y sin grises de baja opacidad. Nada depende solo del color: los checks de
// las metas llevan ícono. En la pantalla de bloqueo iOS pinta todo en un
// solo color.

import SwiftUI
import WidgetKit

// MARK: - Textos de cada estado

enum WidgetCopy {
    static let appName = "Elena"
    static let signedOut = "Abre Elena para empezar"
    static let fasting = "Ayunando"
    static let goalReached = "Ayuno: meta cumplida"
    static let windowOpen = "Ventana abierta"
    static let closeDay = "Tu día sigue abierto"
    static let closeDayHint = "Toca para cerrarlo"
    static let noDay = "Toca para iniciar tu día"
    static let stale = "Toca para registrar tu día"
    static let hidden = "Desbloquea para ver tu día"
    static let goalsTitle = "Metas de hoy"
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
                title: WidgetCopy.goalReached,
                detail: snapshot.fastStart.map { .timer(since: $0) } ?? .none)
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

    /// Texto para VoiceOver: el estado completo ("Metas de hoy, 2 de 4").
    func goalsAccessibility(for display: WidgetDisplay) -> String {
        let g = snapshot.goals ?? .none
        return "\(WidgetCopy.goalsTitle), \(g.done) de \(WidgetGoals.total)"
    }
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
            Text("Hasta las \(date, style: .time)")
        }
    }
}

struct GoalBadge: View {
    let symbol: String
    let name: String
    let done: Bool

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: symbol)
                .font(.body)
                .frame(width: 26, height: 26)
                .opacity(done ? 1 : 0.65)
            if done {
                // El check es un ícono: la meta cumplida no depende del color.
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 12, weight: .bold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .green)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(done ? "cumplida" : "pendiente")")
    }
}

struct GoalsRow: View {
    let goals: WidgetGoals

    var body: some View {
        HStack(spacing: 2) {
            GoalBadge(symbol: "moon.stars.fill", name: "Sueño", done: goals.sleep)
            GoalBadge(symbol: "drop.fill", name: "Agua", done: goals.water)
            GoalBadge(symbol: "figure.run", name: "Ejercicio", done: goals.exercise)
            GoalBadge(symbol: "fork.knife", name: "Comidas", done: goals.meals)
        }
    }
}

/// Marca de Elena (hélice-E, SPEC-326). Imagen vectorial en plantilla: iOS la
/// tiñe según el modo (claro, oscuro, tintado). Una imagen propia no toma
/// tamaño de `.font`, así que el lado sale de `ScaledMetric` y crece con el
/// texto grande; el aro del widget circular (~72 pt) lo contiene de sobra.
struct ElenaMark: View {
    @ScaledMetric(relativeTo: .title2) private var side: CGFloat = 24

    var body: some View {
        Image("ElenaMark")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
            .accessibilityLabel(WidgetCopy.appName)
    }
}

// MARK: - Rectangular (pantalla de bloqueo)

struct RectangularView: View {
    let entry: ElenaEntry
    let display: WidgetDisplay

    var body: some View {
        let lines = entry.lines(for: display)
        VStack(alignment: .leading, spacing: 2) {
            Text(lines.title)
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
            DetailText(detail: lines.detail)
                .font(.subheadline)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Circular (pantalla de bloqueo)

struct CircularView: View {
    let entry: ElenaEntry
    let display: WidgetDisplay

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            switch display.state {
            case .e1, .e2:
                ring
            case .e3:
                Image(systemName: "fork.knife").font(.title2)
                    .accessibilityLabel(WidgetCopy.windowOpen)
            case .e4:
                Image(systemName: "moon.fill").font(.title2)
                    .accessibilityLabel(WidgetCopy.closeDay)
            default:
                ElenaMark()
            }
        }
    }

    private var elapsedHours: Int {
        guard let start = entry.snapshot.fastStart else { return 0 }
        return max(0, Int(entry.date.timeIntervalSince(start) / 3600))
    }

    private var progress: Double {
        guard let start = entry.snapshot.fastStart, let target = entry.snapshot.fastTarget,
            target > start
        else { return 0 }
        let value = entry.date.timeIntervalSince(start) / target.timeIntervalSince(start)
        return min(1, max(0, value))
    }

    private var ring: some View {
        Gauge(value: display.state == .e2 ? 1 : progress) {
            Text(WidgetCopy.fasting)
        } currentValueLabel: {
            Text("\(elapsedHours)")
                .font(.headline)
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .accessibilityLabel(display.state == .e2 ? WidgetCopy.goalReached : WidgetCopy.fasting)
        .accessibilityValue("\(elapsedHours) horas")
    }
}

// MARK: - Pequeño (pantalla de inicio y StandBy)

struct SmallView: View {
    let entry: ElenaEntry
    let display: WidgetDisplay

    private var showsGoalsBlock: Bool {
        switch display.state {
        case .e0, .e7, .hidden, .e6: return false
        default: return true
        }
    }

    var body: some View {
        let lines = entry.lines(for: display)
        let goals = entry.snapshot.goals ?? .none
        ViewThatFits(in: .vertical) {
            // Con espacio: estado, metas y los cuatro íconos.
            VStack(alignment: .leading, spacing: 6) {
                header(lines)
                Spacer(minLength: 2)
                goalsBlock(goals, withIcons: true)
            }
            // Texto grande: sin los íconos.
            VStack(alignment: .leading, spacing: 6) {
                header(lines)
                Spacer(minLength: 2)
                goalsBlock(goals, withIcons: false)
            }
            // Mínimo: solo el estado.
            header(lines)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func header(_ lines: WidgetLines) -> some View {
        if display.state == .e6 {
            // Sin ayuno: las metas son lo principal.
            goalsHeadline
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(lines.title)
                    .font(.headline)
                    .lineLimit(2)
                DetailText(detail: lines.detail)
                    .font(.subheadline)
                    .lineLimit(2)
            }
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder
    private var goalsHeadline: some View {
        let g = entry.snapshot.goals ?? .none
        if display.goalsVisible {
            VStack(alignment: .leading, spacing: 4) {
                GoalsCount(goals: g)
                GoalsRow(goals: g)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(entry.goalsAccessibility(for: display))
        } else {
            Text(WidgetCopy.stale).font(.headline)
        }
    }

    @ViewBuilder
    private func goalsBlock(_ goals: WidgetGoals, withIcons: Bool) -> some View {
        if showsGoalsBlock {
            if display.goalsVisible {
                VStack(alignment: .leading, spacing: 3) {
                    GoalsCount(goals: goals)
                    if withIcons { GoalsRow(goals: goals) }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(entry.goalsAccessibility(for: display))
            } else {
                // Metas vencidas: sin números.
                Text(WidgetCopy.stale).font(.subheadline)
            }
        }
    }
}

/// "Metas de hoy" y "X de N": en una línea si caben; si no, una bajo la otra.
struct GoalsCount: View {
    let goals: WidgetGoals

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(WidgetCopy.goalsTitle).font(.footnote)
                Spacer(minLength: 2)
                Text("\(goals.done) de \(WidgetGoals.total)").font(.headline).bold()
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(WidgetCopy.goalsTitle).font(.footnote)
                Text("\(goals.done) de \(WidgetGoals.total)").font(.headline).bold()
            }
        }
    }
}

// MARK: - Vista de entrada

struct ElenaWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.redactionReasons) private var redactionReasons
    let entry: ElenaEntry

    /// Con el teléfono bloqueado iOS aplica `.privacy`. Solo cuenta si la
    /// persona activó "Ocultar mis datos" (decisión 7: por defecto no).
    private var display: WidgetDisplay {
        entry.display(deviceLocked: redactionReasons.contains(.privacy))
    }

    var body: some View {
        content
            // Desactivado, no se marca nada como sensible para que iOS no
            // oculte los datos por su cuenta (CA-14).
            // El texto "Desbloquea para ver tu día" no es sensible: si lo fuera,
            // iOS lo taparía también.
            .privacySensitive(entry.hideOnLock && display.state != .hidden)
            .widgetURL(deepLink)
            .elenaWidgetBackground(isAccessory: family != .systemSmall)
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryRectangular:
            RectangularView(entry: entry, display: display)
        case .accessoryCircular:
            CircularView(entry: entry, display: display)
        default:
            SmallView(entry: entry, display: display)
        }
    }

    /// Abre Elena en Hoy. `kind` es la lista cerrada de Analytics.
    private var deepLink: URL? {
        let kind: String
        switch family {
        case .accessoryRectangular: kind = "lock_rect"
        case .accessoryCircular: kind = "lock_circular"
        default: kind = "home_small"
        }
        return URL(string: "elena://hoy?src=widget&kind=\(kind)")
    }
}

extension View {
    /// iOS 17 exige un fondo de contenedor; en iOS 16 basta el fondo normal.
    @ViewBuilder
    func elenaWidgetBackground(isAccessory: Bool) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) {
                // En la pantalla de bloqueo, iOS pone su propio fondo.
                if isAccessory { Color.clear } else { Color(.systemBackground) }
            }
        } else if isAccessory {
            self
        } else {
            self.padding().background(Color(.systemBackground))
        }
    }
}
