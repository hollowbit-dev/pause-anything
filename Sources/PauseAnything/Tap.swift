import AppKit

/// One tap of the pause key (right ⌥ unless changed) on its own. It checks whether keys are down rather than listening to typing.
/// A tap doesn't count if it was held, or if another key or the mouse was pressed meanwhile (⌥E, ⌥-click…).
final class PauseTap {
  var onTap: (() -> Void)?
  private var timer: Timer?, downAt: TimeInterval = 0, down = false, spoiled = false
  private let src = CGEventSourceStateID.combinedSessionState

  private var awake: NSObjectProtocol?
  func start() {
    // Without this, App Nap slows the timer and taps get missed.
    awake = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Watching for the pause key")
    poll(every: 1.0 / 30)
  }
  private func poll(every s: TimeInterval) {
    timer?.invalidate()
    let t = Timer(timeInterval: s, repeats: true) { [weak self] _ in self?.tick() }
    t.tolerance = s / 5
    RunLoop.main.add(t, forMode: .common); timer = t
  }
  private var held: Set<Int> = []
  /// Keys and mouse buttons down now (modifiers are checked separately).
  private func pressed() -> Set<Int> {
    var out = Set((0..<128).filter { !(54...63).contains($0) && CGEventSource.keyState(src, key: CGKeyCode($0)) })
    if CGEventSource.buttonState(src, button: .left) { out.insert(1000) }
    if CGEventSource.buttonState(src, button: .right) { out.insert(1001) }
    return out
  }
  private func tick() {
    let key = PauseKey.current, flags = CGEventSource.flagsState(src), now = flags.rawValue & key.bit != 0
    let t = ProcessInfo.processInfo.systemUptime
    if now && !down { down = true; downAt = t; spoiled = false; held = pressed(); poll(every: 1.0 / 120) }   // holding W while pausing is fine
    guard down else { return }
    let mods = flags.intersection([.maskShift, .maskControl, .maskCommand, .maskAlternate, .maskSecondaryFn]).subtracting(key.mask)
    if !mods.isEmpty || flags.rawValue & key.twin != 0 { spoiled = true }
    let nowHeld = pressed()
    if !nowHeld.subtracting(held).isEmpty { spoiled = true }
    held.formIntersection(nowHeld)
    if !now {
      down = false; poll(every: 1.0 / 30)
      if !spoiled, t - downAt < 0.35 { onTap?() }
    }
  }
}
