// Draws the icon in code: a pause symbol with the ice shards the app shatters into. swift scripts/make-icon.swift out.png
import AppKit
let N = 1024.0, cs = CGColorSpace(name: CGColorSpace.sRGB)!
let c = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
func col(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor { CGColor(colorSpace: cs, components: [r, g, b, a])! }
let box = CGRect(x: 100, y: 100, width: 824, height: 824), plate = CGPath(roundedRect: box, cornerWidth: 186, cornerHeight: 186, transform: nil)
c.addPath(plate); c.clip()
c.drawLinearGradient(CGGradient(colorsSpace: cs, colors: [col(0.80,0.93,1), col(0.36,0.66,0.93), col(0.10,0.28,0.55)] as CFArray, locations: [0, 0.5, 1])!, start: CGPoint(x: 260, y: 924), end: CGPoint(x: 760, y: 100), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
// Voronoi-like shards: fixed points, flat facets
var seed: UInt64 = 11
func rnd() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(seed >> 33) / Double(1 << 31) }
var pts: [CGPoint] = []
for y in 0..<5 { for x in 0..<5 { pts.append(CGPoint(x: 100 + (Double(x) + 0.15 + 0.7 * rnd()) * 165, y: 100 + (Double(y) + 0.15 + 0.7 * rnd()) * 165)) } }
for p in pts {
  var poly = [CGPoint(x: 0, y: 0), CGPoint(x: N, y: 0), CGPoint(x: N, y: N), CGPoint(x: 0, y: N)]
  for q in pts where q != p {
    let m = CGPoint(x: (p.x+q.x)/2, y: (p.y+q.y)/2), d = CGPoint(x: q.x-p.x, y: q.y-p.y)
    let side = { (a: CGPoint) in (a.x-m.x)*d.x + (a.y-m.y)*d.y }
    var out: [CGPoint] = []
    for i in poly.indices { let a = poly[i], b = poly[(i+1) % poly.count], sa = side(a), sb = side(b)
      if sa <= 0 { out.append(a) }
      if (sa < 0) != (sb < 0) { let t = sa/(sa-sb); out.append(CGPoint(x: a.x+(b.x-a.x)*t, y: a.y+(b.y-a.y)*t)) } }
    poly = out; if poly.isEmpty { break }
  }
  guard poly.count > 2 else { continue }
  let path = CGMutablePath(); path.addLines(between: poly); path.closeSubpath()
  let v = rnd()
  c.addPath(path); c.setFillColor(v > 0.5 ? col(1,1,1,(v-0.5)*0.42) : col(0.03,0.15,0.36,(0.5-v)*0.36)); c.fillPath()
  c.addPath(path); c.setStrokeColor(col(1,1,1,0.5)); c.setLineWidth(5); c.strokePath()
}
c.saveGState()
c.setShadow(offset: CGSize(width: 0, height: -14), blur: 44, color: col(0.02,0.12,0.32,0.6))
c.setFillColor(col(1,1,1)); c.beginTransparencyLayer(auxiliaryInfo: nil)
for x in [352.0, 552.0] { c.addPath(CGPath(roundedRect: CGRect(x: x, y: 322, width: 120, height: 380), cornerWidth: 36, cornerHeight: 36, transform: nil)) }
c.fillPath(); c.endTransparencyLayer(); c.restoreGState()
let rep = NSBitmapImageRep(cgImage: c.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
