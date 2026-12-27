import AppKit
import Foundation

let W = 618, H = 1000
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext
let cs = CGColorSpaceCreateDeviceRGB()
let colors = [CGColor(red: 0.05, green: 0.09, blue: 0.16, alpha: 1), CGColor(red: 0.09, green: 0.16, blue: 0.28, alpha: 1)] as CFArray
let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])
// accent glow
ctx.setFillColor(CGColor(red: 0.18, green: 0.55, blue: 1.0, alpha: 0.16))
ctx.fillEllipse(in: CGRect(x: -120, y: 620, width: 520, height: 520))

func font(_ name: String, _ size: CGFloat, _ weight: NSFont.Weight = .regular) -> NSFont {
    if let f = NSFont(name: name, size: size) { return f }
    return NSFont.systemFont(ofSize: size, weight: weight)
}
func draw(_ text: String, x: CGFloat, top: CGFloat, w: CGFloat, h: CGFloat, font: NSFont, color: NSColor, align: NSTextAlignment = .left, spacing: CGFloat = 0) {
    let ps = NSMutableParagraphStyle(); ps.alignment = align; ps.lineSpacing = spacing
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .paragraphStyle: ps]
    NSAttributedString(string: text, attributes: attrs).draw(in: CGRect(x: x, y: CGFloat(H) - top - h, width: w, height: h))
}

// top tag
draw("极客折腾 · macOS", x: 44, top: 42, w: 400, h: 34, font: font("PingFangSC-Semibold", 22, .semibold), color: NSColor(calibratedRed: 0.45, green: 0.85, blue: 0.65, alpha: 1))

// big title
draw("Mac mini 2018", x: 42, top: 88, w: 540, h: 70, font: font("HelveticaNeue-Bold", 58, .bold), color: .white)
draw("解锁原生", x: 42, top: 160, w: 540, h: 68, font: font("PingFangSC-Semibold", 54, .bold), color: .white)
let attr2 = NSMutableAttributedString(string: "AirPlay 接收器", attributes: [.font: font("PingFangSC-Semibold", 54, .bold), .foregroundColor: NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.25, alpha: 1)])
attr2.draw(in: CGRect(x: 42, y: CGFloat(H) - 230 - 68, width: 540, height: 68))

draw("OpenCore + FeatureUnlock 折腾实录", x: 44, top: 308, w: 540, h: 36, font: font("PingFangSC-Regular", 24, .regular), color: NSColor(calibratedWhite: 0.78, alpha: 1))

// screenshot card
let img = NSImage(contentsOfFile: "/tmp/out_1.png")!
let cardW: CGFloat = 470
let cardH = cardW * 790.0 / 704.0
let cardX = (CGFloat(W) - cardW) / 2
let cardTop: CGFloat = 360
let cardRect = CGRect(x: cardX, y: CGFloat(H) - cardTop - cardH, width: cardW, height: cardH)

// shadow
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 36, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.55))
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
let path = CGPath(roundedRect: cardRect, cornerWidth: 22, cornerHeight: 22, transform: nil)
ctx.addPath(path); ctx.fillPath()
ctx.restoreGState()

// clip & draw image
ctx.saveGState()
ctx.addPath(CGPath(roundedRect: cardRect.insetBy(dx: 6, dy: 6), cornerWidth: 18, cornerHeight: 18, transform: nil))
ctx.clip()
img.draw(in: cardRect.insetBy(dx: 6, dy: 6), from: .zero, operation: .copy, fraction: 1.0)
ctx.restoreGState()

// bottom chips
let chips = ["T2 芯片", "U 盘引导", "41 分钟实录"]
var cx: CGFloat = 44
for c in chips {
    let cf = font("PingFangSC-Medium", 22, .medium)
    let attrs: [NSAttributedString.Key: Any] = [.font: cf, .foregroundColor: NSColor(calibratedWhite: 0.92, alpha: 1)]
    let sz = (c as NSString).size(withAttributes: attrs)
    let cw = sz.width + 34
    let rect = CGRect(x: cx, y: CGFloat(H) - 912 - 46, width: cw, height: 46)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.13))
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: 23, cornerHeight: 23, transform: nil)); ctx.fillPath()
    (c as NSString).draw(in: CGRect(x: cx + 17, y: CGFloat(H) - 912 - 46 + 8, width: cw, height: 32), withAttributes: attrs)
    cx += cw + 12
}

NSGraphicsContext.restoreGraphicsState()
let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: "/Users/dev/oc-efi-work/airplay_cover.png"))
// also jpg
let jpg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92])!
try! jpg.write(to: URL(fileURLWithPath: "/Users/dev/oc-efi-work/airplay_cover.jpg"))
print("wrote", png.count, jpg.count)
