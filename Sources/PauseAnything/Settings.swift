import AppKit
import ServiceManagement

/// Which key pauses. `bit` is its flag, `twin` the same key on the left side.
enum PauseKey: String, CaseIterable {
  case option, shift, command
  var name: String { ["option": "right Option ⌥", "shift": "right Shift ⇧", "command": "right Command ⌘"][rawValue]! }
  var bit: UInt64 { [.option: 0x40, .shift: 0x04, .command: 0x10][self]! }
  var twin: UInt64 { [.option: 0x20, .shift: 0x02, .command: 0x08][self]! }
  var mask: CGEventFlags { [.option: .maskAlternate, .shift: .maskShift, .command: .maskCommand][self]! }
  static var current: PauseKey {
    get { PauseKey(rawValue: UserDefaults.standard.string(forKey: "key") ?? "") ?? .option }
    set { UserDefaults.standard.set(newValue.rawValue, forKey: "key") }
  }
}

enum Login {
  static var on: Bool { SMAppService.mainApp.status == .enabled }
  static func set(_ v: Bool) throws { if v { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
}
