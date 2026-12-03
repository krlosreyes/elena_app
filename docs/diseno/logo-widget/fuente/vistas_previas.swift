import AppKit
// Uso: render <svg> <outdir> <base>
let args = CommandLine.arguments
let svgURL = URL(fileURLWithPath: args[1]); let out = args[2]; let base = args[3]
guard let img = NSImage(contentsOf: svgURL) else { print("no svg"); exit(1) }

func tinted(_ size: CGFloat, _ color: NSColor) -> NSImage {
    let r = NSImage(size: NSSize(width: size, height: size))
    r.lockFocus()
    NSGraphicsContext.current?.imageInterpolation = .high
    img.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
    color.set()
    NSRect(x: 0, y: 0, width: size, height: size).fill(using: .sourceAtop)
    r.unlockFocus()
    return r
}
func save(_ w: Int, _ h: Int, _ draw: () -> Void, _ name: String) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: w, height: h)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name)"))
}
let accent = NSColor(srgbRed: 0, green: 0xC4/255.0, blue: 0x9A/255.0, alpha: 1)
let darkBg = NSColor(srgbRed: 0x0C/255.0, green: 0x14/255.0, blue: 0x22/255.0, alpha: 1)
let lightBg = NSColor(white: 0.97, alpha: 1)
let s: CGFloat = 3 // @3x

// 1) Tira de tamaños: 12, 16, 20, 24 pt sobre claro y oscuro
let sizes: [CGFloat] = [12, 16, 20, 24]
let pad: CGFloat = 12 * s
let stripW = Int(sizes.reduce(0, +) * s + pad * CGFloat(sizes.count + 1))
let stripH = Int(24 * s + pad * 2)
for (bg, fg, tag) in [(lightBg, NSColor.black, "claro"), (darkBg, NSColor.white, "oscuro"), (darkBg, accent, "oscuro-acento")] {
    save(stripW, stripH, {
        bg.set(); NSRect(x: 0, y: 0, width: stripW, height: stripH).fill()
        var x = pad
        for z in sizes {
            let px = z * s
            tinted(px, fg).draw(in: NSRect(x: x, y: (CGFloat(stripH) - px) / 2, width: px, height: px))
            x += px + pad
        }
    }, "\(base)-tamanos-\(tag).png")
}

// 2) Maqueta del widget pequeño (158x158 pt) con la marca junto a "Ayunando 13:20"
let W: CGFloat = 158 * s
for (bg, fg, sec, tag) in [(NSColor.white, NSColor.black, NSColor(white: 0.25, alpha: 1), "claro"),
                            (NSColor(white: 0.11, alpha: 1), NSColor.white, NSColor(white: 0.85, alpha: 1), "oscuro"),
                            (NSColor(srgbRed: 0.10, green: 0.16, blue: 0.14, alpha: 1), NSColor(srgbRed: 0.55, green: 0.95, blue: 0.80, alpha: 1), NSColor(srgbRed: 0.55, green: 0.95, blue: 0.80, alpha: 0.85), "tintado")] {
    save(Int(W), Int(W), {
        NSColor(white: tag == "claro" ? 0.80 : 0.0, alpha: 1).set()
        NSRect(x: 0, y: 0, width: W, height: W).fill()
        bg.set(); NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: W, height: W), xRadius: 22 * s, yRadius: 22 * s).fill()
        let m: CGFloat = 16 * s
        let head = NSFont.systemFont(ofSize: 17 * s, weight: .semibold)
        let sub = NSFont.monospacedDigitSystemFont(ofSize: 15 * s, weight: .regular)
        let foot = NSFont.systemFont(ofSize: 13 * s, weight: .regular)
        let markPt: CGFloat = 18 * s
        let top = W - m
        // marca a la izquierda del título, centrada con la línea
        let titleY = top - head.ascender + head.descender
        tinted(markPt, fg).draw(in: NSRect(x: m, y: titleY + (head.capHeight - markPt) / 2 + 0 * s - head.descender + 0, width: markPt, height: markPt))
        ("Ayunando" as NSString).draw(at: NSPoint(x: m + markPt + 5 * s, y: titleY), withAttributes: [.font: head, .foregroundColor: fg])
        ("13:20" as NSString).draw(at: NSPoint(x: m, y: titleY - 20 * s), withAttributes: [.font: sub, .foregroundColor: sec])
        ("Metas de hoy" as NSString).draw(at: NSPoint(x: m, y: m + 30 * s), withAttributes: [.font: foot, .foregroundColor: sec])
        ("2 de 4" as NSString).draw(at: NSPoint(x: m + 88 * s, y: m + 29 * s), withAttributes: [.font: NSFont.systemFont(ofSize: 17 * s, weight: .bold), .foregroundColor: fg])
        let syms = ["moon.stars.fill", "drop.fill", "figure.run", "fork.knife"]
        for (i, n) in syms.enumerated() {
            if let sym = NSImage(systemSymbolName: n, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 15 * s, weight: .regular)) {
                let r = NSImage(size: sym.size); r.lockFocus(); sym.draw(at: .zero, from: .zero, operation: .sourceOver, fraction: 1)
                fg.set(); NSRect(origin: .zero, size: sym.size).fill(using: .sourceAtop); r.unlockFocus()
                r.draw(at: NSPoint(x: m + CGFloat(i) * 28 * s, y: m), from: .zero, operation: .sourceOver, fraction: i < 2 ? 1 : 0.65)
            }
        }
    }, "\(base)-widget-pequeno-\(tag).png")
}

// 3) Pantalla de bloqueo: circular (~16 pt) y rectangular con marca a 14 pt
let C: CGFloat = 76 * s
for (fg, tag) in [(NSColor.white, "bloqueo")] {
    let Wt = Int(C + 12 * s + 170 * s + 24 * s), Ht = Int(C + 24 * s)
    save(Wt, Ht, {
        NSColor(srgbRed: 0.16, green: 0.22, blue: 0.36, alpha: 1).set(); NSRect(x: 0, y: 0, width: Wt, height: Ht).fill()
        let o = NSPoint(x: 12 * s, y: 12 * s)
        NSColor(white: 1, alpha: 0.18).set(); NSBezierPath(ovalIn: NSRect(origin: o, size: NSSize(width: C, height: C))).fill()
        let mp: CGFloat = 26 * s // equivalente a .title2 aprox. dentro del circular
        tinted(mp, fg).draw(in: NSRect(x: o.x + (C - mp) / 2, y: o.y + (C - mp) / 2, width: mp, height: mp))
        // rectangular
        let rx = o.x + C + 12 * s
        let head = NSFont.systemFont(ofSize: 15 * s, weight: .semibold)
        let mk: CGFloat = 15 * s
        tinted(mk, fg).draw(in: NSRect(x: rx, y: o.y + C / 2 + 2 * s, width: mk, height: mk))
        ("Elena" as NSString).draw(at: NSPoint(x: rx + mk + 4 * s, y: o.y + C / 2), withAttributes: [.font: head, .foregroundColor: fg])
        ("Abre Elena para empezar" as NSString).draw(at: NSPoint(x: rx, y: o.y + C / 2 - 20 * s), withAttributes: [.font: NSFont.systemFont(ofSize: 13 * s), .foregroundColor: fg.withAlphaComponent(0.9)])
    }, "\(base)-pantalla-bloqueo.png")
}
print("ok \(base)")
