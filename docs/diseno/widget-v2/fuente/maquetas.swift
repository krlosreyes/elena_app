// Maquetas del widget v2 (SPEC-326). Dibuja con AppKit las propuestas A, B y C
// y la versión actual, a @3x (los píxeles reales de un iPhone de 6,1").
//
// Uso:
//   swiftc -O maquetas.swift -o /tmp/maquetas
//   /tmp/maquetas <ElenaMark.svg> <carpeta-salida>
//
// Son aproximaciones: tipografía SF del Mac, símbolos SF Symbols, fondos y
// tintes que imitan iOS. No son capturas de un dispositivo.

import AppKit

let args = CommandLine.arguments
guard args.count >= 3, let markSVG = NSImage(contentsOf: URL(fileURLWithPath: args[1])) else {
    print("uso: maquetas <ElenaMark.svg> <salida>"); exit(1)
}
let outDir = args[2]
let S: CGFloat = 3 // @3x

// MARK: - Colores

func hex(_ h: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((h >> 16) & 255) / 255, green: CGFloat((h >> 8) & 255) / 255,
            blue: CGFloat(h & 255) / 255, alpha: a)
}

struct Theme {
    var name: String
    var bg: NSColor          // fondo del widget (nil en bloqueo)
    var ink: NSColor         // texto principal
    var ink2: NSColor        // texto secundario (alto contraste)
    var accent: NSColor      // barra / anillo del ayuno
    var track: NSColor       // riel de barras y anillos
    var pillars: [NSColor]   // Sueño, Agua, Ejercicio, Comida
    var onFill: NSColor      // ícono dentro de un círculo relleno
    var isLock: Bool
    var hasBackground: Bool
}

// Oscuro: tokens de AppColors (lib/src/core/theme/app_theme.dart).
let dark = Theme(
    name: "oscuro", bg: hex(0x0C1422), ink: hex(0xF1F5F9), ink2: hex(0xB8C4D4),
    accent: hex(0x00C49A), track: NSColor(white: 1, alpha: 0.16),
    pillars: [hex(0x818CF8), hex(0x38BDF8), hex(0x2DD4BF), hex(0xFB923C)],
    onFill: hex(0x020617), isLock: false, hasBackground: true)

// Claro: la app no tiene tema claro. Se usan las mismas familias de color un
// tono más oscuro para llegar a >= 3:1 sobre blanco (ver README).
let light = Theme(
    name: "claro", bg: hex(0xFFFFFF), ink: hex(0x020617), ink2: hex(0x334155),
    accent: hex(0x00866A), track: hex(0x020617, 0.10),
    pillars: [hex(0x4F46E5), hex(0x0284C7), hex(0x0D9488), hex(0xEA580C)],
    onFill: hex(0xFFFFFF), isLock: false, hasBackground: true)

// Tintado (iOS 18): todo en un solo color sobre fondo oscuro.
let tintColor = hex(0xF2C66D)
let tinted = Theme(
    name: "tintado", bg: hex(0x1F1B14), ink: tintColor, ink2: tintColor.withAlphaComponent(0.9),
    accent: tintColor, track: tintColor.withAlphaComponent(0.25),
    pillars: Array(repeating: tintColor, count: 4), onFill: hex(0x1F1B14),
    isLock: false, hasBackground: true)

// Pantalla de bloqueo: iOS pinta todo del color del reloj.
let lockWhite = Theme(
    name: "bloqueo-oscuro", bg: .clear, ink: .white, ink2: .white,
    accent: .white, track: NSColor(white: 1, alpha: 0.30),
    pillars: Array(repeating: .white, count: 4), onFill: hex(0x1E2A44),
    isLock: true, hasBackground: false)
let lockInk = Theme(
    name: "bloqueo-claro", bg: .clear, ink: hex(0x0F172A), ink2: hex(0x0F172A),
    accent: hex(0x0F172A), track: hex(0x0F172A, 0.25),
    pillars: Array(repeating: hex(0x0F172A), count: 4), onFill: hex(0xC9DCF2),
    isLock: true, hasBackground: false)

// MARK: - Estados de ejemplo (no son datos de nadie)

enum Kind { case e1, e2, e3, e6, hidden }

struct St {
    var kind: Kind
    var label: String
    var title: String
    var timer: String = ""
    var hours: String = ""
    var progress: CGFloat = 0
    var goals: [Bool] = [false, false, false, false]
    var amount: [CGFloat] = [0, 0, 0, 0]   // solo B (campo nuevo)
    var windowLeft: CGFloat = 0             // solo B (campo nuevo)
    var done: Int { goals.filter { $0 }.count }
}

let states: [St] = [
    St(kind: .e1, label: "E1 Ayunando", title: "Ayunando", timer: "13:20:05", hours: "13",
       progress: 13.33 / 16, goals: [true, true, false, false], amount: [1, 1, 0.5, 0]),
    St(kind: .e2, label: "E2 Meta cumplida", title: "Meta cumplida", timer: "16:42:10", hours: "16",
       progress: 1, goals: [true, true, false, false], amount: [1, 1, 0.5, 0]),
    St(kind: .e3, label: "E3 Ventana abierta", title: "Ventana abierta",
       goals: [true, true, true, false], amount: [1, 1, 1, 0.5], windowLeft: 0.4),
    St(kind: .e6, label: "E6 Sin ayuno", title: "Metas de hoy",
       goals: [true, true, false, true], amount: [1, 1, 0.75, 1]),
]
let hiddenState = St(kind: .hidden, label: "Oculto (bloqueado)", title: "Elena")

let pillarSymbols = ["moon.fill", "drop.fill", "figure.run", "fork.knife"]
let pillarNames = ["Sueño", "Agua", "Ejercicio", "Comida"]
let windowEnd = "9:16 PM"

// MARK: - Primitivas de dibujo (coordenadas en pt, y hacia abajo)

var ctx: CGContext { NSGraphicsContext.current!.cgContext }

func font(_ size: CGFloat, _ w: NSFont.Weight = .regular, mono: Bool = false) -> NSFont {
    mono ? NSFont.monospacedDigitSystemFont(ofSize: size, weight: w) : NSFont.systemFont(ofSize: size, weight: w)
}

func width(_ s: String, _ f: NSFont) -> CGFloat {
    (s as NSString).size(withAttributes: [.font: f]).width
}

/// Dibuja texto con su caja superior en `y`. Devuelve el ancho.
@discardableResult
func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ f: NSFont, _ c: NSColor, right: CGFloat? = nil) -> CGFloat {
    let w = width(s, f)
    let px = right.map { $0 - w } ?? x
    (s as NSString).draw(at: NSPoint(x: px, y: y), withAttributes: [.font: f, .foregroundColor: c])
    return w
}

/// Texto que se achica hasta `minScale` para caber en `maxW` (como
/// `minimumScaleFactor` de SwiftUI).
@discardableResult
func fitText(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ w: NSFont.Weight,
             _ c: NSColor, maxW: CGFloat, minScale: CGFloat = 0.85, mono: Bool = false) -> CGFloat {
    var sz = size
    while width(s, font(sz, w, mono: mono)) > maxW && sz > size * minScale { sz -= 0.25 }
    return text(s, x, y + (size - sz) * 0.6, font(sz, w, mono: mono), c)
}

/// Texto en varias líneas dentro de `maxW`. Devuelve la altura usada.
@discardableResult
func wrapText(_ s: String, _ x: CGFloat, _ y: CGFloat, _ f: NSFont, _ c: NSColor, maxW: CGFloat) -> CGFloat {
    let r = NSRect(x: x, y: y, width: maxW, height: 200)
    let attr = NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: c])
    let h = attr.boundingRect(with: r.size, options: [.usesLineFragmentOrigin]).height
    attr.draw(with: NSRect(x: x, y: y, width: maxW, height: h), options: [.usesLineFragmentOrigin])
    return h
}

func tintedImage(_ img: NSImage, _ c: NSColor) -> NSImage {
    NSImage(size: img.size, flipped: false) { r in
        img.draw(in: r); c.set(); r.fill(using: .sourceAtop); return true
    }
}

func drawImage(_ img: NSImage, in r: NSRect, _ c: NSColor) {
    let s = img.size
    let k = min(r.width / s.width, r.height / s.height)
    let w = s.width * k, h = s.height * k
    let fr = NSRect(x: r.midX - w / 2, y: r.midY - h / 2, width: w, height: h)
    tintedImage(img, c).draw(in: fr, from: .zero, operation: .sourceOver, fraction: 1,
                             respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high])
}

func symbol(_ name: String, _ r: NSRect, _ c: NSColor, weight: NSFont.Weight = .semibold) {
    let cfg = NSImage.SymbolConfiguration(pointSize: r.height * 3, weight: weight)
    guard let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) else { return }
    drawImage(img, in: r, c)
}

func mark(_ x: CGFloat, _ y: CGFloat, _ side: CGFloat, _ c: NSColor) {
    drawImage(markSVG, in: NSRect(x: x, y: y, width: side, height: side), c)
}

func fillRound(_ r: NSRect, _ radius: CGFloat, _ c: NSColor) {
    c.set(); NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius).fill()
}

/// Barra con riel. `p` de 0 a 1.
func bar(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ p: CGFloat, _ fg: NSColor, _ track: NSColor) {
    fillRound(NSRect(x: x, y: y, width: w, height: h), h / 2, track)
    if p > 0 { fillRound(NSRect(x: x, y: y, width: max(h, w * min(1, p)), height: h), h / 2, fg) }
}

func rad(_ d: CGFloat) -> CGFloat { d * .pi / 180 }

/// Arco en grados, 0 = derecha, sentido horario (y hacia abajo).
func arc(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ a0: CGFloat, _ a1: CGFloat, _ lw: CGFloat, _ c: NSColor) {
    guard a1 > a0 else { return }
    ctx.saveGState()
    ctx.setLineWidth(lw); ctx.setLineCap(.round); ctx.setStrokeColor(c.cgColor)
    ctx.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: rad(a0), endAngle: rad(a1), clockwise: false)
    ctx.strokePath()
    ctx.restoreGState()
}

func circleFill(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ c: NSColor) {
    c.set(); NSBezierPath(ovalIn: NSRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)).fill()
}

func circleStroke(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ lw: CGFloat, _ c: NSColor) {
    c.set(); let p = NSBezierPath(ovalIn: NSRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
    p.lineWidth = lw; p.stroke()
}

/// Ícono de pilar: cumplido = círculo relleno con el ícono calado;
/// pendiente = aro con el ícono. Se distingue por forma, no por color.
func pillarBadge(_ i: Int, _ x: CGFloat, _ y: CGFloat, _ d: CGFloat, _ done: Bool, _ t: Theme) {
    let cx = x + d / 2, cy = y + d / 2
    let col = t.pillars[i]
    if done {
        circleFill(cx, cy, d / 2, col)
        symbol(pillarSymbols[i], NSRect(x: x + d * 0.24, y: y + d * 0.24, width: d * 0.52, height: d * 0.52), t.onFill)
    } else {
        circleStroke(cx, cy, d / 2 - 0.9, 1.8, t.isLock ? t.ink : t.ink2)
        symbol(pillarSymbols[i], NSRect(x: x + d * 0.26, y: y + d * 0.26, width: d * 0.48, height: d * 0.48), t.isLock ? t.ink : t.ink2)
    }
}

/// Barra de metas en 4 tramos (uno por pilar, en el orden de Hoy).
func segmentedGoals(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ g: [Bool], _ t: Theme) {
    let gap: CGFloat = 4
    let sw = (w - gap * 3) / 4
    for i in 0..<4 {
        let r = NSRect(x: x + CGFloat(i) * (sw + gap), y: y, width: sw, height: h)
        fillRound(r, h / 2, g[i] ? t.pillars[i] : t.track)
    }
}

// MARK: - Lienzo

func render(_ w: CGFloat, _ h: CGFloat, _ name: String, _ draw: () -> Void) {
    let pw = Int(w * S), ph = Int(h * S)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pw, pixelsHigh: ph, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    let g = NSGraphicsContext(bitmapImageRep: rep)!
    let cg = g.cgContext
    cg.translateBy(x: 0, y: CGFloat(ph)); cg.scaleBy(x: S, y: -S)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
    print("ok \(name)")
}

func at(_ x: CGFloat, _ y: CGFloat, _ body: () -> Void) {
    ctx.saveGState(); ctx.translateBy(x: x, y: y); body(); ctx.restoreGState()
}

// Tamaños de un iPhone de 6,1" (393 pt de ancho): pequeño 158, mediano 338×158,
// rectangular 172×76, circular 76, en línea ≈ 257×26.
let SM: CGFloat = 158, MW: CGFloat = 338, RW: CGFloat = 172, RH: CGFloat = 76, CD: CGFloat = 76
let pad: CGFloat = 16

func widgetBackground(_ w: CGFloat, _ h: CGFloat, _ t: Theme) {
    if t.hasBackground {
        fillRound(NSRect(x: 0, y: 0, width: w, height: h), 22, t.bg)
    }
}

// MARK: - Versión actual (build 97), para comparar

func smallCurrent(_ s: St, _ t: Theme) {
    widgetBackground(SM, SM, t)
    at(pad, pad) {
        let cw = SM - 2 * pad
        switch s.kind {
        case .e6:
            text("Metas de hoy", 0, 0, font(13), t.ink)
            text("\(s.done) de 4", 0, 0, font(17, .bold), t.ink, right: cw)
            currentIcons(s, 0, 24, t)
        default:
            let title = s.kind == .e2 ? "Ayuno: meta cumplida" : s.title
            let h = wrapText(title, 0, 0, font(17, .semibold), t.ink, maxW: cw)
            let detail = s.kind == .e3 ? "Hasta las \(windowEnd)" : s.timer
            text(detail, 0, h + 2, font(15, mono: true), t.ink)
            text("Metas de hoy", 0, cw - 52, font(13), t.ink)
            text("\(s.done) de 4", 0, cw - 54, font(17, .bold), t.ink, right: cw)
            currentIcons(s, 0, cw - 28, t)
        }
    }
}

func currentIcons(_ s: St, _ x: CGFloat, _ y: CGFloat, _ t: Theme) {
    for i in 0..<4 {
        let r = NSRect(x: x + CGFloat(i) * 28, y: y, width: 22, height: 22)
        symbol(pillarSymbols[i], r, t.ink.withAlphaComponent(s.goals[i] ? 1 : 0.65))
        if s.goals[i] {
            circleFill(r.maxX - 2, r.maxY - 2, 6, NSColor.systemGreen)
            symbol("checkmark", NSRect(x: r.maxX - 5.5, y: r.maxY - 5.5, width: 7, height: 7), .white, weight: .black)
        }
    }
}

func rectCurrent(_ s: St, _ t: Theme) {
    let title: String, detail: String
    switch s.kind {
    case .e1: title = s.title; detail = s.timer
    case .e2: title = "Ayuno: meta cumplida"; detail = s.timer
    case .e3: title = s.title; detail = "Hasta las \(windowEnd)"
    case .e6: title = "Metas de hoy"; detail = "\(s.done) de 4"
    case .hidden: title = "Elena"; detail = "Desbloquea para ver tu día"
    }
    let h = wrapText(title, 0, 8, font(17, .semibold), t.ink, maxW: RW)
    wrapText(detail, 0, 8 + h + 1, font(15, mono: s.kind == .e1 || s.kind == .e2), t.ink, maxW: RW)
}

func circularCurrent(_ s: St, _ t: Theme) {
    circleFill(CD / 2, CD / 2, CD / 2, NSColor(white: 1, alpha: t.ink == .white ? 0.16 : 0.0).blended(withFraction: 0, of: .clear)!)
    if t.ink != .white { circleFill(CD / 2, CD / 2, CD / 2, t.ink.withAlphaComponent(0.10)) }
    switch s.kind {
    case .e1, .e2:
        arc(CD / 2, CD / 2, CD / 2 - 6, -90, -90 + 360 * s.progress, 6, t.ink)
        if s.progress < 1 { arc(CD / 2, CD / 2, CD / 2 - 6, -90 + 360 * s.progress, 270, 6, t.track) }
        let f = font(17, .semibold)
        text(s.hours, CD / 2 - width(s.hours, f) / 2, CD / 2 - 11, f, t.ink)
    case .e3: symbol("fork.knife", NSRect(x: CD / 2 - 12, y: CD / 2 - 12, width: 24, height: 24), t.ink)
    default: mark(CD / 2 - 12, CD / 2 - 12, 24, t.ink)
    }
}

// MARK: - Circular nuevo (igual en A, B y C; B agrega la ventana)

/// Anillo abierto (300°) con la marca en el hueco de abajo, como los medidores
/// del sistema. El número va al centro.
func circularV2(_ s: St, _ t: Theme, windowRing: Bool = false) {
    let c = CD / 2, r = CD / 2 - 6, lw: CGFloat = 6
    let a0: CGFloat = 120, span: CGFloat = 300
    circleFill(c, c, CD / 2, t.ink == .white ? NSColor(white: 1, alpha: 0.16) : t.ink.withAlphaComponent(0.10))
    func ring(_ p: CGFloat) {
        arc(c, c, r, a0, a0 + span, lw, t.track)
        if p > 0 { arc(c, c, r, a0, a0 + span * min(1, p), lw, t.ink) }
    }
    switch s.kind {
    case .e1, .e2:
        ring(s.progress)
        mark(c - 7, CD - 17, 14, t.ink)
        let f = font(24, .bold)
        if s.kind == .e2 {
            symbol("checkmark", NSRect(x: c - 6, y: 15, width: 12, height: 12), t.ink, weight: .heavy)
            text(s.hours, c - width(s.hours, f) / 2, 26, f, t.ink)
        } else {
            text(s.hours, c - width(s.hours, f) / 2, 20, f, t.ink)
        }
    case .e3:
        if windowRing {
            ring(s.windowLeft)
            mark(c - 7, CD - 17, 14, t.ink)
        }
        symbol("fork.knife", NSRect(x: c - 7, y: windowRing ? 13 : 12, width: 14, height: 14), t.ink)
        let f = font(19, .bold)
        text("9:16", c - width("9:16", f) / 2, windowRing ? 26 : 27, f, t.ink)
        if !windowRing {
            let p = font(13, .semibold); text("PM", c - width("PM", p) / 2, 48, p, t.ink)
        }
    case .e6:
        // Las 4 metas como 4 tramos del anillo.
        let gap: CGFloat = 10, seg = (span - gap * 3) / 4
        for i in 0..<4 {
            let s0 = a0 + CGFloat(i) * (seg + gap)
            arc(c, c, r, s0, s0 + seg, lw, s.goals[i] ? t.ink : t.track)
        }
        mark(c - 7, CD - 17, 14, t.ink)
        let f = font(22, .bold), small = font(13, .semibold)
        text("\(s.done)", c - width("\(s.done)", f) / 2, 14, f, t.ink)
        text("de 4", c - width("de 4", small) / 2, 40, small, t.ink)
    case .hidden:
        mark(c - 13, c - 13, 26, t.ink)
    }
}

// MARK: - Propuesta A: marca y barra del ayuno (sin campos nuevos)

func smallA(_ s: St, _ t: Theme) {
    widgetBackground(SM, SM, t)
    let cw = SM - 2 * pad
    at(pad, pad) {
        // Fila 1: marca + estado.
        mark(0, 0, 18, t.accent == t.ink ? t.ink : t.accent)
        fitText(s.title, 24, -0.5, 15, .semibold, t.ink, maxW: cw - 24, minScale: 0.9)
        if s.kind == .e2 {
            // sin espacio extra: el sello va junto al tiempo
        }
        switch s.kind {
        case .e1, .e2:
            text(s.timer, 0, 22, font(26, .semibold, mono: true), t.ink)
            bar(0, 58, cw, 10, s.progress, t.accent, t.track)
            if s.kind == .e2 {
                circleFill(cw - 5, 63, 9, t.accent)
                symbol("checkmark", NSRect(x: cw - 10, y: 58, width: 10, height: 10), t.hasBackground ? t.bg : t.onFill, weight: .black)
            }
            goalsFooterA(s, t, cw, top: 76)
        case .e3:
            text("Hasta las", 0, 24, font(15), t.ink)
            text(windowEnd, 0, 40, font(26, .semibold), t.ink)
            goalsFooterA(s, t, cw, top: 76)
        case .e6:
            text("\(s.done) de 4", 0, 22, font(30, .bold), t.ink)
            segmentedGoals(0, 62, cw, 10, s.goals, t)
            for i in 0..<4 { pillarBadge(i, CGFloat(i) * 33.3, 96, 26, s.goals[i], t) }
        case .hidden:
            wrapText("Desbloquea para ver tu día", 0, 26, font(17, .semibold), t.ink, maxW: cw)
        }
    }
}

func goalsFooterA(_ s: St, _ t: Theme, _ cw: CGFloat, top: CGFloat) {
    // "Metas de hoy" + "2 de 4" no caben en 126 pt: etiqueta corta (a aprobar).
    text("Metas", 0, top + 1, font(15, .medium), t.ink)
    text("\(s.done) de 4", 0, top, font(17, .bold), t.ink, right: cw)
    for i in 0..<4 { pillarBadge(i, CGFloat(i) * 33.3, top + 24, 26, s.goals[i], t) }
}

func rectA(_ s: St, _ t: Theme) {
    let y0: CGFloat = 4
    mark(0, y0 + 1, 15, t.ink)
    switch s.kind {
    case .e1, .e2:
        fitText(s.title, 20, y0, 15, .semibold, t.ink, maxW: RW - 20)
        text(s.timer, 0, y0 + 19, font(22, .semibold, mono: true), t.ink)
        bar(0, y0 + 51, RW - (s.kind == .e2 ? 18 : 0), 8, s.progress, t.ink, t.track)
        if s.kind == .e2 { symbol("checkmark.circle.fill", NSRect(x: RW - 14, y: y0 + 48, width: 14, height: 14), t.ink) }
    case .e3:
        fitText(s.title, 20, y0, 15, .semibold, t.ink, maxW: RW - 20)
        text("Hasta las \(windowEnd)", 0, y0 + 20, font(17, .semibold), t.ink)
        text("Metas de hoy", 0, y0 + 46, font(15), t.ink)
        text("\(s.done) de 4", 0, y0 + 45, font(17, .bold), t.ink, right: RW)
    case .e6:
        fitText(s.title, 20, y0, 15, .semibold, t.ink, maxW: RW - 20)
        text("\(s.done) de 4", 0, y0 + 18, font(24, .bold), t.ink)
        segmentedGoals(0, y0 + 52, RW, 8, s.goals, t)
    case .hidden:
        text("Elena", 20, y0, font(15, .semibold), t.ink)
        wrapText("Desbloquea para ver tu día", 0, y0 + 20, font(15), t.ink, maxW: RW)
    }
}

/// Opcional (familia nueva): en línea, sobre la hora.
func inlineA(_ s: St, _ t: Theme) {
    mark(0, 5, 15, t.ink)
    let line: String
    switch s.kind {
    case .e1: line = "Ayunando \(s.timer)"
    case .e2: line = "Ayuno: meta cumplida \(s.timer)"
    case .e3: line = "Ventana abierta hasta las \(windowEnd)"
    case .e6: line = "Metas de hoy: \(s.done) de 4"
    case .hidden: line = "Desbloquea para ver tu día"
    }
    fitText(line, 20, 3, 15, .medium, t.ink, maxW: 257 - 20, minScale: 0.85, mono: true)
}

// MARK: - Propuesta B: barra por pilar (campos nuevos)

func pillarBarRow(_ i: Int, _ s: St, _ t: Theme, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, named: Bool) {
    let col = t.pillars[i]
    if named {
        symbol(pillarSymbols[i], NSRect(x: x, y: y + 1, width: 16, height: 16), col)
        text(pillarNames[i], x + 22, y, font(15, .medium), t.ink)
        if s.goals[i] {
            symbol("checkmark.circle.fill", NSRect(x: x + w - 16, y: y + 1, width: 16, height: 16), col)
        }
        bar(x, y + 21, w, 6, s.amount[i], col, t.track)
    } else {
        symbol(pillarSymbols[i], NSRect(x: x, y: y, width: 16, height: 16), col)
        bar(x + 21, y + 5, w - 21, 7, s.amount[i], col, t.track)
    }
}

func smallB(_ s: St, _ t: Theme) {
    widgetBackground(SM, SM, t)
    let cw = SM - 2 * pad
    at(pad, pad) {
        mark(0, 0, 18, t.accent == t.ink ? t.ink : t.accent)
        fitText(s.title, 24, -0.5, 15, .semibold, t.ink, maxW: cw - 24, minScale: 0.9)
        switch s.kind {
        case .e1, .e2:
            text(s.timer, 0, 21, font(22, .semibold, mono: true), t.ink)
            bar(0, 50, cw, 8, s.progress, t.accent, t.track)
        case .e3:
            fitText("Hasta las \(windowEnd)", 0, 23, 15, .semibold, t.ink, maxW: cw)
            bar(0, 50, cw, 8, s.windowLeft, t.accent, t.track)
        case .e6:
            text("\(s.done) de 4", 0, 22, font(24, .bold), t.ink)
        case .hidden:
            wrapText("Desbloquea para ver tu día", 0, 26, font(17, .semibold), t.ink, maxW: cw)
        }
        if s.kind != .hidden {
            let half = (cw - 10) / 2
            for i in 0..<4 {
                let col = CGFloat(i % 2), row = CGFloat(i / 2)
                pillarBarRow(i, s, t, col * (half + 10), 66 + row * 20, half, named: false)
            }
            if s.kind != .e6 {
                text("Metas", 0, 107, font(15, .medium), t.ink)
                text("\(s.done) de 4", 0, 106, font(17, .bold), t.ink, right: cw)
            }
        }
    }
}

func mediumB(_ s: St, _ t: Theme) {
    widgetBackground(MW, SM, t)
    let leftW: CGFloat = 138
    at(pad, pad) {
        mark(0, 0, 20, t.accent == t.ink ? t.ink : t.accent)
        fitText(s.title, 26, 0, 15, .semibold, t.ink, maxW: leftW - 26, minScale: 0.9)
        switch s.kind {
        case .e1, .e2:
            text(s.timer, 0, 26, font(26, .semibold, mono: true), t.ink)
            bar(0, 64, leftW, 10, s.progress, t.accent, t.track)
            text("Meta 16 h", 0, 80, font(15), t.ink2, right: leftW)
            if s.kind == .e2 {
                symbol("checkmark.circle.fill", NSRect(x: 0, y: 80, width: 18, height: 18), t.accent)
            }
        case .e3:
            text("Hasta las", 0, 28, font(15), t.ink)
            text(windowEnd, 0, 44, font(26, .semibold), t.ink)
            bar(0, 80, leftW, 10, s.windowLeft, t.accent, t.track)
        case .e6:
            text("\(s.done) de 4", 0, 26, font(34, .bold), t.ink)
            segmentedGoals(0, 72, leftW, 10, s.goals, t)
        case .hidden:
            wrapText("Desbloquea para ver tu día", 0, 30, font(17, .semibold), t.ink, maxW: leftW)
        }
        if s.kind != .hidden {
            // separador
            fillRound(NSRect(x: leftW + 12, y: 0, width: 1, height: SM - 2 * pad), 0.5, t.track)
            let rx = leftW + 26, rw = MW - 2 * pad - rx
            text("Metas de hoy", rx, 1, font(15, .medium), t.ink)
            text("\(s.done) de 4", rx, 0, font(17, .bold), t.ink, right: rx + rw)
            for i in 0..<4 { pillarBarRow(i, s, t, rx, 24 + CGFloat(i) * 26, rw, named: true) }
        }
    }
}

func rectB(_ s: St, _ t: Theme) {
    let y0: CGFloat = 3
    mark(0, y0 + 1, 15, t.ink)
    switch s.kind {
    case .hidden:
        text("Elena", 20, y0, font(15, .semibold), t.ink)
        wrapText("Desbloquea para ver tu día", 0, y0 + 20, font(15), t.ink, maxW: RW)
        return
    case .e6:
        fitText(s.title, 20, y0, 15, .semibold, t.ink, maxW: RW - 20)
        text("\(s.done) de 4", 0, y0 + 18, font(22, .bold), t.ink)
    case .e3:
        fitText(s.title, 20, y0, 15, .semibold, t.ink, maxW: RW - 20)
        text("Hasta las \(windowEnd)", 0, y0 + 20, font(15, .semibold), t.ink)
    default:
        fitText(s.title, 20, y0, 15, .semibold, t.ink, maxW: RW - 20)
        let tw = text(s.timer, 0, y0 + 19, font(17, .semibold, mono: true), t.ink)
        bar(tw + 8, y0 + 26, RW - tw - 8, 7, s.progress, t.ink, t.track)
    }
    for i in 0..<4 { pillarBadge(i, CGFloat(i) * 25, y0 + 46, 21, s.goals[i], t) }
    text("\(s.done) de 4", 0, y0 + 47, font(17, .bold), t.ink, right: RW)
}

/// Lo que pidió Carlos, tal cual, en la pantalla de bloqueo: 4 barras. Se
/// muestra para evaluarlo a tamaño real; no se recomienda.
func rectFourBars(_ s: St, _ t: Theme) {
    let y0: CGFloat = 3
    mark(0, y0 + 1, 15, t.ink)
    fitText(s.title, 20, y0, 15, .semibold, t.ink, maxW: RW - 20)
    text(s.timer, 0, y0 + 19, font(17, .semibold, mono: true), t.ink)
    let w = (RW - 3 * 6) / 4
    for i in 0..<4 {
        let x = CGFloat(i) * (w + 6)
        symbol(pillarSymbols[i], NSRect(x: x, y: y0 + 44, width: 11, height: 11), t.ink)
        bar(x, y0 + 60, w, 4, s.amount[i], t.ink, t.track)
    }
}

// MARK: - Propuesta C: anillos como en Hoy (sin campos nuevos)

func smallC(_ s: St, _ t: Theme) {
    widgetBackground(SM, SM, t)
    let cw = SM - 2 * pad
    at(pad, pad) {
        mark(0, 0, 18, t.accent == t.ink ? t.ink : t.accent)
        fitText(s.title, 24, -0.5, 15, .semibold, t.ink, maxW: cw - 24, minScale: 0.9)
        if s.kind == .hidden {
            wrapText("Desbloquea para ver tu día", 0, 26, font(17, .semibold), t.ink, maxW: cw)
            return
        }
        // Anillo grande (ayuno) a la izquierda.
        let d: CGFloat = 66, cx = d / 2, cy = 26 + d / 2, r = d / 2 - 5
        switch s.kind {
        case .e1, .e2:
            arc(cx, cy, r, -90, 270, 9, t.track)
            arc(cx, cy, r, -90, -90 + 360 * s.progress, 9, t.accent)
            let f = font(22, .bold), u = font(13, .semibold)
            let w1 = width(s.hours, f), w2 = width(" h", u)
            text(s.hours, cx - (w1 + w2) / 2, cy - 14, f, t.ink)
            text(" h", cx - (w1 + w2) / 2 + w1, cy - 6, u, t.ink)
            text(s.timer, 0, 102, font(15, .semibold, mono: true), t.ink)
        case .e3:
            arc(cx, cy, r, -90, 270, 9, t.track)
            symbol("fork.knife", NSRect(x: cx - 6, y: cy - 21, width: 12, height: 12), t.ink2)
            let f = font(17, .bold)
            text("9:16", cx - width("9:16", f) / 2, cy - 8, f, t.ink)
            let p = font(13, .semibold); text("PM", cx - width("PM", p) / 2, cy + 10, p, t.ink)
            text("Metas", 0, 102, font(15, .medium), t.ink)
        case .e6:
            let gap: CGFloat = 14, seg = (360 - gap * 4) / 4
            for i in 0..<4 {
                let s0 = -90 + gap / 2 + CGFloat(i) * (seg + gap)
                arc(cx, cy, r, s0, s0 + seg, 9, s.goals[i] ? t.pillars[i] : t.track)
            }
            let f = font(22, .bold)
            text("\(s.done)", cx - width("\(s.done)", f) / 2, cy - 18, f, t.ink)
            let u = font(13, .semibold); text("de 4", cx - width("de 4", u) / 2, cy + 6, u, t.ink)
            text("Metas de hoy", 0, 102, font(15, .medium), t.ink)
        case .hidden: break
        }
        // 2×2 mini anillos de pilares a la derecha (lleno = cumplida).
        let md: CGFloat = 28, gx = cw - 2 * md - 6
        for i in 0..<4 {
            let x = gx + CGFloat(i % 2) * (md + 6), y = 26 + CGFloat(i / 2) * (md + 8)
            let mcx = x + md / 2, mcy = y + md / 2, mr = md / 2 - 2.5
            arc(mcx, mcy, mr, -90, 270, 4, s.goals[i] ? t.pillars[i] : t.track)
            symbol(pillarSymbols[i], NSRect(x: x + 8, y: y + 8, width: md - 16, height: md - 16),
                   s.goals[i] ? t.pillars[i] : t.ink2)
        }
        if s.kind != .e6 {
            text("\(s.done) de 4", 0, 100, font(17, .bold), t.ink, right: cw)
        }
    }
}

func rectC(_ s: St, _ t: Theme) {
    let d: CGFloat = 50, cx = d / 2, cy = RH / 2, r = d / 2 - 4
    if s.kind == .hidden {
        mark(0, 4, 15, t.ink)
        text("Elena", 20, 3, font(15, .semibold), t.ink)
        wrapText("Desbloquea para ver tu día", 0, 23, font(15), t.ink, maxW: RW)
        return
    }
    switch s.kind {
    case .e1, .e2:
        arc(cx, cy, r, -90, 270, 6, t.track)
        arc(cx, cy, r, -90, -90 + 360 * s.progress, 6, t.ink)
        let f = font(19, .bold)
        text(s.hours, cx - width(s.hours, f) / 2, cy - 12, f, t.ink)
    case .e3:
        arc(cx, cy, r, -90, 270, 6, t.track)
        symbol("fork.knife", NSRect(x: cx - 9, y: cy - 9, width: 18, height: 18), t.ink)
    case .e6:
        let gap: CGFloat = 16, seg = (360 - gap * 4) / 4
        for i in 0..<4 {
            let s0 = -90 + gap / 2 + CGFloat(i) * (seg + gap)
            arc(cx, cy, r, s0, s0 + seg, 6, s.goals[i] ? t.ink : t.track)
        }
        let f = font(19, .bold)
        text("\(s.done)", cx - width("\(s.done)", f) / 2, cy - 12, f, t.ink)
    case .hidden: break
    }
    let x0 = d + 8, w = RW - x0
    mark(x0, 5, 14, t.ink)
    fitText(s.title, x0 + 18, 3, 15, .semibold, t.ink, maxW: w - 18, minScale: 0.86)
    switch s.kind {
    case .e1, .e2: text(s.timer, x0, 22, font(17, .semibold, mono: true), t.ink)
    case .e3: fitText("Hasta las \(windowEnd)", x0, 23, 15, .semibold, t.ink, maxW: w)
    case .e6: text("\(s.done) de 4", x0, 21, font(17, .bold), t.ink)
    case .hidden: break
    }
    for i in 0..<4 { pillarBadge(i, x0 + CGFloat(i) * 24, 48, 20, s.goals[i], t) }
}

// MARK: - Hojas

let gutter: CGFloat = 22, labelH: CGFloat = 22, headH: CGFloat = 44

func sheetBackground(_ w: CGFloat, _ h: CGFloat, _ t: Theme) {
    switch t.name {
    case "claro": hex(0xE5E7EB).set(); NSRect(x: 0, y: 0, width: w, height: h).fill()
    case "bloqueo-oscuro":
        NSGradient(starting: hex(0x1E2A44), ending: hex(0x0B1020))!.draw(in: NSRect(x: 0, y: 0, width: w, height: h), angle: -90)
    case "bloqueo-claro":
        NSGradient(starting: hex(0xDCE8F5), ending: hex(0xB9CFE8))!.draw(in: NSRect(x: 0, y: 0, width: w, height: h), angle: -90)
    default: NSColor.black.set(); NSRect(x: 0, y: 0, width: w, height: h).fill()
    }
}

func labelColor(_ t: Theme) -> NSColor {
    (t.name == "claro" || t.name == "bloqueo-claro") ? hex(0x0F172A) : NSColor(white: 0.92, alpha: 1)
}

/// Hoja de pantalla de inicio: una fila de pequeños y, opcional, una de medianos.
func homeSheet(_ name: String, _ heading: String, _ t: Theme, _ smallF: (St, Theme) -> Void,
               medium: ((St, Theme) -> Void)? = nil) {
    let cols = states.count
    let w = gutter + CGFloat(cols) * (SM + gutter)
    var h = headH + labelH + SM + gutter
    if medium != nil { h += labelH + SM + gutter + SM + gutter }
    render(w, h, name) {
        sheetBackground(w, h, t)
        text(heading, gutter, 14, font(17, .semibold), labelColor(t))
        for (i, s) in states.enumerated() {
            let x = gutter + CGFloat(i) * (SM + gutter)
            text(s.label, x, headH, font(13, .medium), labelColor(t))
            at(x, headH + labelH) { smallF(s, t) }
        }
        if let medium {
            let y = headH + labelH + SM + gutter
            text("Mediano (familia nueva)", gutter, y, font(13, .medium), labelColor(t))
            for (i, s) in states.enumerated() {
                let x = gutter + CGFloat(i % 2) * (MW + gutter)
                let yy = y + labelH + CGFloat(i / 2) * (SM + gutter)
                at(x, yy) { medium(s, t) }
            }
        }
    }
}

/// Hoja de pantalla de bloqueo: rectangulares y circulares en cada estado,
/// más extras opcionales.
func lockSheet(_ name: String, _ heading: String, _ t: Theme, rect: (St, Theme) -> Void,
               circular: (St, Theme) -> Void, inline: ((St, Theme) -> Void)? = nil,
               extra: (String, (St, Theme) -> Void)? = nil) {
    let all = states + [hiddenState]
    let colW: CGFloat = 190
    let w = gutter + CGFloat(all.count) * (colW + gutter)
    var h = headH + labelH + RH + gutter + CD + gutter
    if inline != nil { h += labelH + 2 * 34 + gutter }
    if extra != nil { h += labelH + RH + gutter }
    render(w, h, name) {
        sheetBackground(w, h, t)
        text(heading, gutter, 14, font(17, .semibold), labelColor(t))
        for (i, s) in all.enumerated() {
            let x = gutter + CGFloat(i) * (colW + gutter)
            var y = headH
            text(s.label, x, y, font(13, .medium), labelColor(t))
            y += labelH
            at(x, y) { rect(s, t) }
            y += RH + gutter
            at(x, y) { circular(s, t) }
            y += CD + gutter
            if let inline, i == 0 {
                text("En línea (opcional, familia nueva), un estado por fila", x, y, font(13, .medium), labelColor(t))
                for (j, sj) in all.enumerated() {
                    let col = CGFloat(j % 3), row = CGFloat(j / 3)
                    at(x + col * (280 + gutter), y + labelH + row * 34) { inline(sj, t) }
                }
            }
            if let extra, i == 0 {
                text(extra.0, x, y, font(13, .medium), labelColor(t))
                at(x, y + labelH) { extra.1(s, t) }
            }
        }
    }
}

/// Las tres propuestas lado a lado en E1, oscuro.
func comparison() {
    let s = states[0], t = dark
    let items: [(String, (St, Theme) -> Void)] = [("Hoy (build 97)", smallCurrent), ("A", smallA), ("B", smallB), ("C", smallC)]
    let w = gutter + CGFloat(items.count) * (SM + gutter)
    let h = headH + labelH + SM + gutter + labelH + RH + gutter
    let rects: [(St, Theme) -> Void] = [rectCurrent, rectA, rectB, rectC]
    render(w, h, "comparativa-ayunando-oscuro.png") {
        sheetBackground(w, h, t)
        text("Ayunando (E1), modo oscuro: pequeño de inicio y rectangular de bloqueo", gutter, 14, font(17, .semibold), labelColor(t))
        for (i, it) in items.enumerated() {
            let x = gutter + CGFloat(i) * (SM + gutter)
            text(it.0, x, headH, font(13, .medium), labelColor(t))
            at(x, headH + labelH) { it.1(s, t) }
            let y = headH + labelH + SM + gutter
            fillRound(NSRect(x: x - 6, y: y + labelH - 6, width: RW + 12, height: RH + 12), 12, hex(0x1E2A44))
            at(x, y + labelH) { rects[i](s, lockWhite) }
        }
    }
}

// MARK: - Salida

homeSheet("actual-inicio-oscuro.png", "Hoy (build 97): pequeño, modo oscuro", dark, smallCurrent)
homeSheet("actual-inicio-claro.png", "Hoy (build 97): pequeño, modo claro", light, smallCurrent)
lockSheet("actual-bloqueo.png", "Hoy (build 97): pantalla de bloqueo", lockWhite, rect: rectCurrent, circular: circularCurrent)

for t in [dark, light, tinted] {
    homeSheet("propuesta-a-inicio-\(t.name).png", "A · Marca y barra del ayuno · pequeño, \(t.name)", t, smallA)
    homeSheet("propuesta-b-inicio-\(t.name).png", "B · Barra por pilar · pequeño y mediano, \(t.name)", t, smallB, medium: mediumB)
    homeSheet("propuesta-c-inicio-\(t.name).png", "C · Anillos como en Hoy · pequeño, \(t.name)", t, smallC)
}
for t in [lockWhite, lockInk] {
    let tag = t.name == "bloqueo-oscuro" ? "fondo oscuro" : "fondo claro, reloj oscuro"
    lockSheet("propuesta-a-\(t.name).png", "A · pantalla de bloqueo (\(tag))", t, rect: rectA,
              circular: { s, th in circularV2(s, th) }, inline: inlineA)
    lockSheet("propuesta-b-\(t.name).png", "B · pantalla de bloqueo (\(tag))", t, rect: rectB,
              circular: { s, th in circularV2(s, th, windowRing: true) },
              extra: ("4 barras por pilar a tamaño real: no se recomienda", rectFourBars))
    lockSheet("propuesta-c-\(t.name).png", "C · pantalla de bloqueo (\(tag))", t, rect: rectC,
              circular: { s, th in circularV2(s, th) })
}
comparison()
