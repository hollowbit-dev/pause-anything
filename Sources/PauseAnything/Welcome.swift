import SwiftUI

struct Welcome: View {
  @State private var key = PauseKey.current
  @State private var login = Login.on
  var done: () -> Void
  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Text("Tap \(key.name)").font(.system(size: 30, weight: .semibold))
      Text("The game or app in front freezes. Tap again, click the ice or press Esc to carry on.")
        .font(.system(size: 15)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      Picker("Pause key", selection: $key) { ForEach(PauseKey.allCases, id: \.self) { Text($0.name).tag($0) } }
        .onChange(of: key) { PauseKey.current = key }
      Toggle("Open when I log in", isOn: $login).onChange(of: login) {
        do { try Login.set(login) } catch { login = Login.on }
      }
      Text("Online games will disconnect if you pause them. Resume before you shut down, or unsaved progress is lost.")
        .font(.system(size: 13)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      HStack { Spacer(); Button("Got it", action: done).keyboardShortcut(.defaultAction).controlSize(.large) }
    }.padding(28).frame(width: 420)
  }
}

final class WelcomeWindow {
  private var win: NSWindow?
  func show() {
    if win == nil {
      let w = NSWindow(contentViewController: NSHostingController(rootView: Welcome { [weak self] in self?.win?.close() }))
      w.title = "Pause Anything"; w.styleMask = [.titled, .closable]; w.isReleasedWhenClosed = false; win = w
    }
    win?.center(); win?.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
  }
}
