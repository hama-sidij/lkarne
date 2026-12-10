import AppKit
// Usage : swift Outils/GenererIcone.swift Lkarne/Assets.xcassets/AppIcon.appiconset/AppIcon.png
// Logo L'karne : carnet de crédit + pièce dorée au croissant et à l'étoile
let s = 1024.0
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(s), height: Int(s), bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
func c(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: a) }
let vert = c(0.04, 0.43, 0.31), vertFonce = c(0.02, 0.28, 0.20)

// Fond
NSGradient(starting: c(0.07, 0.58, 0.40), ending: vertFonce)!.draw(in: NSRect(x: 0, y: 0, width: s, height: s), angle: -60)

// Carnet (légèrement incliné)
ctx.saveGState()
ctx.translateBy(x: 480, y: 520); ctx.rotate(by: 0.07); ctx.translateBy(x: -480, y: -520)
ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 40, color: c(0, 0, 0, 0.35).cgColor)
let page = NSRect(x: 250, y: 215, width: 470, height: 600)
c(1.0, 0.975, 0.92).setFill()
NSBezierPath(roundedRect: page, xRadius: 50, yRadius: 50).fill()
ctx.setShadow(offset: .zero, blur: 0, color: nil)
// Lignes et écritures
let longueurs: [Double] = [250, 190, 280, 160, 230]
for (j, l) in longueurs.enumerated() {
    let y = 690 - Double(j) * 96
    vert.withAlphaComponent(0.15).setFill()
    NSBezierPath(roundedRect: NSRect(x: 320, y: y, width: 340, height: 7), xRadius: 3.5, yRadius: 3.5).fill()
    vert.withAlphaComponent(0.55).setFill()
    NSBezierPath(roundedRect: NSRect(x: 325, y: y + 20, width: l, height: 24), xRadius: 12, yRadius: 12).fill()
}
// Anneaux de reliure
for i in 0..<6 {
    let y = 270 + Double(i) * 96
    c(0.95, 0.72, 0.10).setFill()
    NSBezierPath(roundedRect: NSRect(x: 212, y: y, width: 80, height: 30), xRadius: 15, yRadius: 15).fill()
}
ctx.restoreGState()

// Pièce dorée
let centre = CGPoint(x: 712, y: 300), r = 178.0
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 34, color: c(0, 0, 0, 0.35).cgColor)
c(0.88, 0.62, 0.05).setFill()
NSBezierPath(ovalIn: NSRect(x: centre.x - r, y: centre.y - r, width: 2 * r, height: 2 * r)).fill()
ctx.restoreGState()
NSGradient(starting: c(1.0, 0.86, 0.35), ending: c(0.93, 0.66, 0.05))!
    .draw(in: NSBezierPath(ovalIn: NSRect(x: centre.x - r + 12, y: centre.y - r + 12, width: 2 * r - 24, height: 2 * r - 24)), angle: -70)
let anneau = NSBezierPath(ovalIn: NSRect(x: centre.x - 140, y: centre.y - 140, width: 280, height: 280))
anneau.lineWidth = 9; c(0.80, 0.55, 0.02, 0.6).setStroke(); anneau.stroke()

// Croissant (ouvert vers le haut) et étoile, comme sur le drapeau
let disque = NSBezierPath(ovalIn: NSRect(x: centre.x - 92, y: centre.y - 112, width: 184, height: 184))
ctx.saveGState()
disque.addClip()
let croissant = NSBezierPath(rect: NSRect(x: centre.x - 120, y: centre.y - 140, width: 240, height: 240))
croissant.append(NSBezierPath(ovalIn: NSRect(x: centre.x - 96, y: centre.y - 66, width: 192, height: 192)))
croissant.windingRule = .evenOdd
vert.setFill(); croissant.fill()
ctx.restoreGState()
vert.setFill()
let etoile = NSBezierPath()
let ce = CGPoint(x: centre.x, y: centre.y + 22)
for k in 0..<10 {
    let rayon = k % 2 == 0 ? 40.0 : 16.0
    let a = Double.pi / 2 + Double(k) * Double.pi / 5
    let p = CGPoint(x: ce.x + rayon * cos(a), y: ce.y + rayon * sin(a))
    k == 0 ? etoile.move(to: p) : etoile.line(to: p)
}
etoile.close(); etoile.fill()

let img = ctx.makeImage()!
try! NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
