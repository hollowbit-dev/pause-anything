import AppKit
import Carbon
import HotKey

/// While a frozen app is in front, claims every plain key plus the dangerous ⌘ shortcuts, so nothing queues up and
/// lands when it wakes. It never takes keyboard focus: fullscreen Windows games minimise themselves if they lose it.
final class KeyShield {
  private var keys: [HotKey] = []
  var onEsc: (() -> Void)?
  var on: Bool { !keys.isEmpty }
  func set(_ want: Bool) {
    if want == on { return }
    guard want else { keys = []; return }
    // 54...63 are modifiers; media and volume keys aren't ordinary key codes, so they keep working.
    for k in UInt32(0)..<127 where !(54...63).contains(k) { claim(k, 0) ; claim(k, UInt32(shiftKey)) }
    for k in [kVK_ANSI_Q, kVK_ANSI_W, kVK_ANSI_H, kVK_ANSI_M, kVK_Return] { claim(UInt32(k), UInt32(cmdKey)) }
    claim(UInt32(kVK_ANSI_H), UInt32(cmdKey | optionKey)); claim(UInt32(kVK_Return), UInt32(optionKey)); claim(UInt32(kVK_F4), UInt32(optionKey))
  }
  private func claim(_ code: UInt32, _ mods: UInt32) {
    let h = HotKey(carbonKeyCode: code, carbonModifiers: mods)
    if code == UInt32(kVK_Escape), mods == 0 { h.keyDownHandler = { [weak self] in DispatchQueue.main.async { self?.onEsc?() } } }
    keys.append(h)
  }
}
