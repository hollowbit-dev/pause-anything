import AppKit
import MetalKit

final class IcePanel: NSPanel {
  var onThaw: (() -> Void)?
  override var canBecomeKey: Bool { true }
  override func mouseDown(with e: NSEvent) { onThaw?() }
  override func rightMouseDown(with e: NSEvent) {}
  override func keyDown(with e: NSEvent) { if e.keyCode == 53 { onThaw?() } }       // Esc
  override func performKeyEquivalent(with e: NSEvent) -> Bool { true }              // swallow ⌘Q, ⌘W…
}

final class IceView: MTKView, MTKViewDelegate {
  struct U { var size = SIMD2<Float>(); var grow: Float = 0; var crack: Float = 0; var seed: Float = 0; var scale: Float = 1 }
  private var u = U(), queue: MTLCommandQueue!, pipe: MTLRenderPipelineState!
  private var t0 = CACurrentMediaTime(), cracking = false, done: (() -> Void)?

  init?(ice frame: CGRect) {
    guard let d = MTLCreateSystemDefaultDevice(), let q = d.makeCommandQueue() else { return nil }
    super.init(frame: frame, device: d)
    queue = q
    do {
      let lib = try d.makeLibrary(source: iceShader, options: nil), p = MTLRenderPipelineDescriptor()
      p.vertexFunction = lib.makeFunction(name: "vs"); p.fragmentFunction = lib.makeFunction(name: "fs")
      p.colorAttachments[0].pixelFormat = colorPixelFormat
      pipe = try d.makeRenderPipelineState(descriptor: p)
    } catch { NSLog("ice shader: \(error)"); return nil }
    layer?.isOpaque = false
    clearColor = MTLClearColorMake(0, 0, 0, 0)
    u.seed = .random(in: 0..<100)
    preferredFramesPerSecond = 60
    delegate = self
  }
  required init(coder: NSCoder) { fatalError() }

  func crack(_ finished: @escaping () -> Void) {
    done = finished; cracking = true; t0 = CACurrentMediaTime(); isPaused = false
  }
  func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}
  func draw(in view: MTKView) {
    let t = Float(CACurrentMediaTime() - t0)
    if cracking { u.crack = min(1, t / 0.6) } else { let x = min(1, t / 0.9); u.grow = 1 - pow(1 - x, 3) }
    u.size = SIMD2(Float(drawableSize.width), Float(drawableSize.height))
    u.scale = Float(window?.backingScaleFactor ?? 2)
    guard let rp = currentRenderPassDescriptor, let dr = currentDrawable, let c = queue.makeCommandBuffer(),
          let e = c.makeRenderCommandEncoder(descriptor: rp) else { return }
    e.setRenderPipelineState(pipe)
    e.setFragmentBytes(&u, length: MemoryLayout<U>.stride, index: 0)
    e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
    e.endEncoding(); c.present(dr); c.commit()
    if cracking, u.crack >= 1 { isPaused = true; let d = done; done = nil; DispatchQueue.main.async { d?() } }
    else if !cracking, u.grow >= 1 { isPaused = true }    // costs nothing while frozen
  }
}

let iceShader = """
#include <metal_stdlib>
using namespace metal;
struct U { float2 size; float grow, crack, seed, scale; };
vertex float4 vs(uint i [[vertex_id]]) { float2 p = float2((i << 1) & 2, i & 2); return float4(p * 2 - 1, 0, 1); }
static float2 h2(float2 p) { p = float2(dot(p, float2(127.1,311.7)), dot(p, float2(269.5,183.3))); return fract(sin(p) * 43758.5453); }
static float n(float2 p) { float2 i = floor(p), f = fract(p); f = f*f*(3-2*f);
  return mix(mix(h2(i).x, h2(i+float2(1,0)).x, f.x), mix(h2(i+float2(0,1)).x, h2(i+float2(1,1)).x, f.x), f.y); }
static float fbm(float2 p) { float a = .5, s = 0; for (int i = 0; i < 5; i++) { s += a*n(p); p = float2x2(1.6,1.2,-1.2,1.6)*p; a *= .5; } return s; }
static float3 vor(float2 p) { float2 i = floor(p), f = fract(p); float d1 = 8, d2 = 8, id = 0;
  for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { float2 g = float2(x,y), o = h2(i+g); float d = length(g+o-f);
    if (d < d1) { d2 = d1; d1 = d; id = h2(i+g+7.).x; } else if (d < d2) d2 = d; }
  return float3(d1, d2 - d1, id); }
fragment float4 fs(float4 pos [[position]], constant U &u [[buffer(0)]]) {
  float2 px = pos.xy / u.scale, sz = u.size / u.scale;
  float2 e = min(px, sz - px);
  float edge = min(e.x, e.y) / (0.5 * min(sz.x, sz.y));
  float2 q = px / 95 + u.seed;
  float warp = fbm(q * 1.3);
  float3 c1 = vor(q * 1.5 + warp * 1.6), c2 = vor(q * 5 + warp * 2.5);
  float needles = pow(1 - smoothstep(0., .22, c1.y), 2.) * .8 + pow(1 - smoothstep(0., .2, c2.y), 3.) * .4;
  float front = u.grow * 1.35 - edge - (fbm(q * 2.2) - .5) * .55;       // frost creeping in from the edges
  float cover = smoothstep(0., .16, front);
  float rim = smoothstep(0., .04, front) * (1 - smoothstep(.04, .2, front)) * (1 - u.grow);
  float thick = mix(.20, .86, pow(saturate(1 - edge * 1.15), 1.7));
  float a = cover * saturate(thick * (.62 + .5 * fbm(q * 3.5)) + needles * .30 * (1 - edge * .55));
  float3 col = mix(float3(.46,.70,.90), float3(.93,.98,1), saturate(needles * .75 + fbm(q * 4) * .5));
  a = max(a, rim * .8); col = mix(col, float3(1), rim);
  if (u.crack > 0) {
    float3 s = vor(px / 150 + u.seed * 3);
    float r = length(px - sz * .5) / length(sz * .5);
    float hit = smoothstep(0., .08, u.crack * 2.6 - r);
    float line = (1 - smoothstep(0., .035, s.y)) * hit;
    float gone = smoothstep(0., .22, u.crack * 1.5 - .30 - r * .35 - s.z * .45);
    a = mix(a, 1., line * .9) * (1 - gone); col = mix(col, float3(1), line);
  }
  return float4(col * a, a);
}
"""
