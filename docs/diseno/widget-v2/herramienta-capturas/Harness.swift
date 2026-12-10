// SPEC-326 v2 — Arnés de capturas. Dibuja las VISTAS REALES del widget
// (ios/ElenaWidget/WidgetViews.swift) dentro de una app mínima del simulador y
// guarda un PNG por escenario. No es el widget colocado en la pantalla: no hay
// `AccessoryWidgetBackground` ni fondo del sistema, así que el arnés pone un
// fondo propio (círculo translúcido en el circular, papel tapiz en el bloqueo).
// El tiempo del ayuno y la barra son los reales del sistema (`.timer`,
// `ProgressView(timerInterval:)`).
//
// Uso: ver build.sh. Salida: carpeta pasada en OUT_DIR.

import SwiftUI
import UIKit
import WidgetKit

struct Scenario {
    var name: String
    var family: WidgetFamily
    var snapshot: WidgetSnapshot
    var hideOnLock = false
    var locked = false
    var dark = true
    var size: DynamicTypeSize = .large
    var accented = false
    /// Tamaño del marco del widget, para el mediano (338 x 158 en un iPhone de
    /// 6,1"; 321 x 148 en el SE; 364 x 170 en el Pro Max).
    var frame = CGSize(width: 338, height: 158)
}

let now = Date()

func windowClose() -> Date {
    var c = Calendar.current.dateComponents([.year, .month, .day], from: now)
    c.hour = 21; c.minute = 16
    let d = Calendar.current.date(from: c)!
    return d > now ? d : d.addingTimeInterval(86_400)
}

func fasting(elapsed: TimeInterval, goals: WidgetGoals) -> WidgetSnapshot {
    let start = now.addingTimeInterval(-elapsed)
    return WidgetSnapshot(
        kind: .fasting, fastStart: start, fastTarget: start.addingTimeInterval(16 * 3600),
        windowEnd: start.addingTimeInterval(24 * 3600),
        closeDay: start.addingTimeInterval(24.5 * 3600),
        stale: start.addingTimeInterval(50 * 3600),
        metasValidUntil: start.addingTimeInterval(24.5 * 3600), goals: goals)
}

let g2 = WidgetGoals(sleep: true, water: true, exercise: false, meals: false)
let g3 = WidgetGoals(sleep: true, water: true, exercise: true, meals: false)
let g3b = WidgetGoals(sleep: true, water: true, exercise: false, meals: true)

let e1 = fasting(elapsed: 13 * 3600 + 20 * 60 + 5, goals: g2)
let e2 = fasting(elapsed: 16 * 3600 + 42 * 60 + 10, goals: g2)
let e3 = WidgetSnapshot(
    kind: .window, windowEnd: windowClose(), closeDay: windowClose().addingTimeInterval(1800),
    stale: now.addingTimeInterval(40 * 3600),
    metasValidUntil: now.addingTimeInterval(10 * 3600), goals: g3)
let e4 = WidgetSnapshot(
    kind: .closeDay, closeDay: now.addingTimeInterval(-60), stale: now.addingTimeInterval(40 * 3600),
    metasValidUntil: now.addingTimeInterval(10 * 3600), goals: g3)
let e6 = WidgetSnapshot(
    kind: .noFast, metasValidUntil: now.addingTimeInterval(10 * 3600), goals: g3b)
// Sin día iniciado (E5) y datos vencidos (E7), para el mediano.
let e5 = WidgetSnapshot(
    kind: .noDay, metasValidUntil: now.addingTimeInterval(10 * 3600), goals: g2)
let e7 = WidgetSnapshot(
    kind: .fasting, fastStart: now.addingTimeInterval(-60 * 3600),
    fastTarget: now.addingTimeInterval(-44 * 3600), stale: now.addingTimeInterval(-60),
    metasValidUntil: now.addingTimeInterval(-10 * 3600), goals: g2)
// E3 con la hora de cierre ya vencida (aún no llega el aviso) y E1 con las
// metas vencidas.
let e3Past = WidgetSnapshot(
    kind: .window, windowEnd: now.addingTimeInterval(-10 * 60),
    closeDay: now.addingTimeInterval(20 * 60), stale: now.addingTimeInterval(40 * 3600),
    metasValidUntil: now.addingTimeInterval(20 * 60), goals: g3)
// E4 realista: las metas vencen a la misma hora que "Cierra tu día" (CA-9).
let e4Real = WidgetSnapshot(
    kind: .closeDay, closeDay: now.addingTimeInterval(-60), stale: now.addingTimeInterval(40 * 3600),
    metasValidUntil: now.addingTimeInterval(-60), goals: g3)
let e1Stale = WidgetSnapshot(
    kind: .fasting, fastStart: now.addingTimeInterval(-13 * 3600 - 20 * 60 - 5),
    fastTarget: now.addingTimeInterval(2 * 3600 + 40 * 60),
    windowEnd: now.addingTimeInterval(10 * 3600),
    closeDay: now.addingTimeInterval(10 * 3600 + 1800), stale: now.addingTimeInterval(36 * 3600),
    metasValidUntil: now.addingTimeInterval(-60), goals: g2)

// MARK: - V4: avance por pilar

func amount(_ cur: Int, _ goal: Int, est: Bool = false) -> WidgetPillarAmount {
    WidgetPillarAmount(cur: cur, goal: goal, estimated: est)
}

func withAvance(_ base: WidgetSnapshot, _ goals: WidgetGoals, _ progress: WidgetProgress?) -> WidgetSnapshot {
    var s = base
    s.goals = goals
    s.progress = progress
    return s
}

let none4 = WidgetGoals.none
let all4 = WidgetGoals(sleep: true, water: true, exercise: true, meals: true)

/// Seis juegos de avance (SPEC-326 V4, "Capturas de simulador").
let avances: [(String, WidgetGoals, WidgetProgress?)] = [
    ("cero", none4, WidgetProgress(
        sleep: amount(0, 480), water: amount(0, 2500), exercise: amount(0, 20), meals: amount(0, 2))),
    // Ejercicio 29 de 30 min: pendiente al 90 % (tope), sin ✓.
    ("parcial", none4, WidgetProgress(
        sleep: amount(400, 480), water: amount(1250, 2500), exercise: amount(29, 30), meals: amount(1, 2))),
    ("cumplido", all4, WidgetProgress(
        sleep: amount(480, 480), water: amount(2500, 2500), exercise: amount(20, 20), meals: amount(2, 2))),
    ("mas100", all4, WidgetProgress(
        sleep: amount(600, 480), water: amount(3100, 2500), exercise: amount(45, 30), meals: amount(3, 2))),
    ("estimado", WidgetGoals(sleep: false, water: false, exercise: false, meals: false), WidgetProgress(
        sleep: amount(480, 480, est: true), water: amount(1250, 2500), exercise: amount(10, 20),
        meals: amount(1, 2))),
    ("sin-progress", WidgetGoals(sleep: true, water: false, exercise: true, meals: false), nil),
]

func v4Scenarios() -> [Scenario] {
    var out: [Scenario] = []
    let bases: [(String, WidgetSnapshot)] = [("e1", e1), ("e6", e6)]
    for (aname, goals, progress) in avances {
        for (bname, base) in bases {
            let snap = withAvance(base, goals, progress)
            for fam in [("pequeno", WidgetFamily.systemSmall), ("mediano", .systemMedium)] {
                for mode in ["oscuro", "claro", "tintado"] {
                    out.append(Scenario(
                        name: "v4-\(fam.0)-\(bname)-\(aname)-\(mode)", family: fam.1, snapshot: snap,
                        dark: mode != "claro", accented: mode == "tintado"))
                }
            }
        }
    }
    // Sueño sin ningún dato, metas vencidas y Oculto.
    let sinSueno = withAvance(e1, none4, WidgetProgress(
        water: amount(1250, 2500), exercise: amount(10, 20), meals: amount(1, 2)))
    let vencidas = withAvance(e1Stale, none4, avances[1].2)
    for fam in [("pequeno", WidgetFamily.systemSmall), ("mediano", .systemMedium)] {
        for dark in [true, false] {
            let m = dark ? "oscuro" : "claro"
            out.append(Scenario(name: "v4-\(fam.0)-e1-sin-sueno-\(m)", family: fam.1, snapshot: sinSueno, dark: dark))
            out.append(Scenario(name: "v4-\(fam.0)-e1-metas-vencidas-\(m)", family: fam.1, snapshot: vencidas, dark: dark))
            out.append(Scenario(
                name: "v4-\(fam.0)-oculto-\(m)", family: fam.1, snapshot: withAvance(e1, none4, avances[1].2),
                hideOnLock: true, locked: true, dark: dark))
        }
    }
    // Mediano en texto grande: variante 4 con pilares cumplidos (✓ al centro) y
    // las cifras más largas, en los tres marcos y cuatro tamaños de texto.
    let largas = withAvance(e1, none4, WidgetProgress(
        sleep: amount(400, 450), water: amount(1250, 2450), exercise: amount(120, 120), meals: amount(1, 2)))
    let largasHechas = withAvance(
        e1, WidgetGoals(sleep: false, water: false, exercise: true, meals: false),
        WidgetProgress(sleep: amount(400, 450), water: amount(1250, 2450),
                       exercise: amount(120, 120), meals: amount(1, 2)))
    let largasEst = withAvance(e1, none4, WidgetProgress(
        sleep: amount(450, 450, est: true), water: amount(1250, 2450), exercise: amount(10, 120),
        meals: amount(1, 2)))
    let todasHechasLargas = withAvance(e1, all4, WidgetProgress(
        sleep: amount(480, 450), water: amount(2450, 2450), exercise: amount(120, 120), meals: amount(2, 2)))
    let frames: [(String, CGSize)] = [
        ("338", CGSize(width: 338, height: 158)), ("se", CGSize(width: 321, height: 148)),
        ("promax", CGSize(width: 364, height: 170)),
    ]
    let sizes: [(String, DynamicTypeSize)] = [
        ("xsmall", .xSmall), ("large", .large), ("xxxl", .xxxLarge), ("ax5", .accessibility5),
    ]
    let sets: [(String, WidgetSnapshot)] = [
        ("largas", largas), ("largas-hecha", largasHechas), ("largas-est", largasEst),
        ("largas-todo-hecho", todasHechasLargas),
    ]
    for (sname, snap) in sets {
        for (fname, fr) in frames {
            for (tname, ts) in sizes {
                out.append(Scenario(
                    name: "v4-mediano-\(sname)-\(tname)-\(fname)", family: .systemMedium, snapshot: snap,
                    size: ts, frame: fr))
            }
        }
    }
    // Rectangular y circular, para confirmar que no cambian (CA-V4-14).
    for fam in [("rectangular", WidgetFamily.accessoryRectangular), ("circular", .accessoryCircular)] {
        for (sname, snap) in [("e1", withAvance(e1, avances[1].1, avances[1].2)), ("e6", withAvance(e6, avances[1].1, avances[1].2))] {
            out.append(Scenario(name: "v4-\(fam.0)-\(sname)", family: fam.1, snapshot: snap))
        }
    }
    return out
}

func buildScenarios() -> [Scenario] {
    if ProcessInfo.processInfo.environment["HARNESS_ONLY"] == "v4" { return v4Scenarios() }
    var out: [Scenario] = []
    let states: [(String, WidgetSnapshot, Bool)] = [
        ("e1", e1, false), ("e2", e2, false), ("e3", e3, false), ("e4", e4, false),
        ("e6", e6, false), ("e0", .signedOut, false), ("oculto", e1, true),
    ]
    let families: [(String, WidgetFamily)] = [
        ("pequeno", .systemSmall), ("rectangular", .accessoryRectangular),
        ("circular", .accessoryCircular),
    ]
    for (fname, fam) in families {
        for (sname, snap, hidden) in states {
            for dark in [true, false] {
                for (tname, ts) in [("", DynamicTypeSize.large), ("-texto-max", .accessibility5),
                                    ("-texto-grande", .xxxLarge)] {
                    out.append(Scenario(
                        name: "\(fname)-\(sname)-\(dark ? "oscuro" : "claro")\(tname)",
                        family: fam, snapshot: snap, hideOnLock: hidden, locked: hidden,
                        dark: dark, size: ts))
                }
            }
        }
    }
    // Tintado (iOS 18): solo el pequeño, un color sobre fondo oscuro.
    for (sname, snap, _) in states.prefix(5) where sname != "e4" {
        out.append(Scenario(
            name: "pequeno-\(sname)-tintado", family: .systemSmall, snapshot: snap, accented: true))
    }
    out += mediumScenarios(states)
    return out
}

/// Mediano (SPEC-326 V3): 9 estados x oscuro y claro x Large, xxxLarge y
/// accesibilidad 5; casos de vencidos; tintado; y SE y Pro Max.
func mediumScenarios(_ base: [(String, WidgetSnapshot, Bool)]) -> [Scenario] {
    var out: [Scenario] = []
    let states: [(String, WidgetSnapshot, Bool)] =
        base.map { $0.0 == "e4" ? ("e4", e4Real, false) : $0 }
        + [("e5", e5, false), ("e7", e7, false)]
    let order = ["e1", "e2", "e3", "e4", "e5", "e6", "e7", "e0", "oculto"]
    let sorted = order.map { n in states.first { $0.0 == n }! }
    let sizes: [(String, DynamicTypeSize)] = [
        ("", .large), ("-texto-grande", .xxxLarge), ("-texto-max", .accessibility5),
    ]
    for (sname, snap, hidden) in sorted {
        for dark in [true, false] {
            for (tname, ts) in sizes {
                out.append(Scenario(
                    name: "mediano-\(sname)-\(dark ? "oscuro" : "claro")\(tname)",
                    family: .systemMedium, snapshot: snap, hideOnLock: hidden, locked: hidden,
                    dark: dark, size: ts))
            }
        }
    }
    for dark in [true, false] {
        out.append(Scenario(
            name: "mediano-e3-hora-vencida-\(dark ? "oscuro" : "claro")",
            family: .systemMedium, snapshot: e3Past, dark: dark))
        out.append(Scenario(
            name: "mediano-e1-metas-vencidas-\(dark ? "oscuro" : "claro")",
            family: .systemMedium, snapshot: e1Stale, dark: dark))
    }
    for (sname, snap, _) in sorted where ["e1", "e2", "e3", "e6"].contains(sname) {
        out.append(Scenario(
            name: "mediano-\(sname)-tintado", family: .systemMedium, snapshot: snap,
            accented: true))
    }
    for (sname, snap, _) in sorted where ["e1", "e6"].contains(sname) {
        out.append(Scenario(
            name: "mediano-\(sname)-claro-se", family: .systemMedium, snapshot: snap,
            dark: false, frame: CGSize(width: 321, height: 148)))
        out.append(Scenario(
            name: "mediano-\(sname)-claro-promax", family: .systemMedium, snapshot: snap,
            dark: false, frame: CGSize(width: 364, height: 170)))
    }
    return out
}

struct HarnessView: View {
    let s: Scenario

    var body: some View {
        let entry = ElenaEntry(date: now, snapshot: s.snapshot, hideOnLock: s.hideOnLock)
        let scheme: ColorScheme = s.dark ? .dark : .light
        let content = ElenaWidgetContent(entry: entry, family: s.family, deviceLocked: s.locked)
            .environment(\.colorScheme, scheme)
            .environment(\.dynamicTypeSize, s.size)
            .environment(\.widgetRenderingMode, s.accented ? .accented : .fullColor)
            .foregroundStyle(s.accented ? Color(red: 0.95, green: 0.78, blue: 0.43) : Color.primary)
        switch s.family {
        case .systemSmall:
            let style = SmallStyle(scheme: scheme, renderingMode: s.accented ? .accented : .fullColor)
            content.padding(16).frame(width: 158, height: 158)
                .background(s.accented ? Color(red: 0.12, green: 0.105, blue: 0.08) : style.background)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        case .systemMedium:
            let style = SmallStyle(scheme: scheme, renderingMode: s.accented ? .accented : .fullColor)
            content.padding(16).frame(width: s.frame.width, height: s.frame.height)
                .background(s.accented ? Color(red: 0.12, green: 0.105, blue: 0.08) : style.background)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        case .accessoryRectangular:
            content.frame(width: 172, height: 76)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.10)))
                .padding(0)
        default:
            content.frame(width: 76, height: 76)
                .background(Circle().fill(Color.primary.opacity(0.16)))
        }
    }
}

final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    var queue = buildScenarios()
    let outDir: String = {
        let d = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true)[0] + "/caps"
        try? FileManager.default.createDirectory(atPath: d, withIntermediateDirectories: true)
        return d
    }()

    func application(
        _ app: UIApplication,
        didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = UIViewController()
        window?.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { self.next() }
        return true
    }

    func next() {
        guard !queue.isEmpty else { print("HARNESS DONE"); exit(0) }
        let s = queue.removeFirst()
        let host = UIHostingController(rootView: HarnessView(s: s))
        host.overrideUserInterfaceStyle = s.dark ? .dark : .light
        host.view.backgroundColor = (s.family == .systemSmall || s.family == .systemMedium)
            ? (s.dark ? UIColor(white: 0.04, alpha: 1) : UIColor(red: 0.90, green: 0.91, blue: 0.93, alpha: 1))
            : (s.dark ? UIColor(red: 0.07, green: 0.10, blue: 0.19, alpha: 1)
                      : UIColor(red: 0.82, green: 0.88, blue: 0.96, alpha: 1))
        let root = window!.rootViewController!
        root.addChild(host)
        // La vista anfitriona cabe el mediano (hasta 364 pt de ancho).
        host.view.frame = CGRect(x: 0, y: 100, width: 400, height: 240)
        root.view.addSubview(host.view)
        host.didMove(toParent: root)
        // Margen alrededor del widget para ver bordes y desbordes.
        let size = host.sizeThatFits(in: CGSize(width: 400, height: 240))
        host.view.frame = CGRect(x: 0, y: 100, width: size.width + 16, height: size.height + 16)
        host.view.layoutIfNeeded()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            let r = UIGraphicsImageRenderer(
                bounds: host.view.bounds,
                format: { let f = UIGraphicsImageRendererFormat(); f.scale = 3; return f }())
            let img = r.image { _ in host.view.drawHierarchy(in: host.view.bounds, afterScreenUpdates: true) }
            do { try img.pngData()?.write(to: URL(fileURLWithPath: "\(self.outDir)/\(s.name).png")) } catch { print("ERR", error) }
            host.view.removeFromSuperview(); host.removeFromParent()
            self.next()
        }
    }
}

@main
enum Entry {
    static func main() {
        UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(AppDelegate.self))
    }
}
