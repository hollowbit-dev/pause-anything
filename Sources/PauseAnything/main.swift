import AppKit

if CommandLine.arguments.contains("--watchdog") { Watchdog.main() }

final class Session {
  let app: NSRunningApplication, procs: [Proc]
  var panels: [IcePanel] = []
  init(_ a: NSRunningApplication, _ p: [Proc]) { app = a; procs = p }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  var item: NSStatusItem!, watchdog: Watchdog?
  var sessions: [pid_t: Session] = [:]
  let tap = PauseTap()
  let menu = NSMenu(), shield = KeyShield(), welcome = WelcomeWindow()

  func applicationDidFinishLaunching(_ n: Notification) {
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    menu.delegate = self; item.menu = menu
    watchdog = Watchdog()
    shield.onEsc = { [weak self] in
      if let self, let a = NSWorkspace.shared.frontmostApplication, let s = self.sessions[a.processIdentifier] { self.thaw(s) }
    }
    NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in self?.updateShield() }
    tap.onTap = { [weak self] in self?.toggle() }
    tap.start()
    NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] n in
      if let a = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication { self?.drop(a.processIdentifier) }
    }
    if ProcessInfo.processInfo.environment["PA_TEST"] != nil {     // automated tests only
      DistributedNotificationCenter.default().addObserver(forName: .init("pauseanything.test"), object: nil, queue: .main) { [weak self] n in
        if let s = n.object as? String, let p = pid_t(s), let a = NSRunningApplication(processIdentifier: p) { self?.toggle(a) }
      }
    }
    refresh()
    if !UserDefaults.standard.bool(forKey: "welcomed") {
      UserDefaults.standard.set(true, forKey: "welcomed")
      if ProcessInfo.processInfo.environment["PA_TEST"] == nil { welcome.show() }
    }
  }
  func applicationWillTerminate(_ n: Notification) { for s in sessions.values { Freezer.thaw(s.procs) } }

  func toggle(_ target: NSRunningApplication? = nil) {
    guard let app = target ?? NSWorkspace.shared.frontmostApplication else { return }
    if let s = sessions[app.processIdentifier] { return thaw(s) }
    if let why = Guard.reason(app) { return say(why) }
    let procs = Freezer.family(of: app.processIdentifier)
    guard !procs.isEmpty else { return }
    // The watchdog must know before anything stops, so a crash can't strand the app.
    if watchdog?.hold(held() + procs) != true {
      watchdog = Watchdog()
      guard watchdog?.hold(held() + procs) == true else { return say("Couldn't start the safety helper, so nothing was paused.") }
    }
    let s = Session(app, procs)
    sessions[app.processIdentifier] = s
    updateShield()
    showIce(s)                                   // ice first, so input never reaches the frozen app
    guard Freezer.freeze(procs) else { drop(app.processIdentifier); return say("\(app.localizedName ?? "That app") wouldn't let me pause it.") }
    refresh()
  }
  func thaw(_ s: Session) {
    guard sessions.removeValue(forKey: s.app.processIdentifier) != nil else { return }
    Freezer.thaw(s.procs)
    _ = watchdog?.hold(held())
    for p in s.panels {
      p.ignoresMouseEvents = true
      if let v = p.contentView as? IceView { v.crack { p.orderOut(nil) } } else { p.orderOut(nil) }
    }
    refresh()
  }
  func drop(_ pid: pid_t) {
    guard let s = sessions.removeValue(forKey: pid) else { return }
    Freezer.thaw(s.procs); s.panels.forEach { $0.orderOut(nil) }
    _ = watchdog?.hold(held()); refresh()
  }
  func held() -> [Proc] { sessions.values.flatMap(\.procs) }

  func showIce(_ s: Session) {
    let pids = Set(s.procs.map(\.pid))
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    let top = NSScreen.screens.first?.frame.maxY ?? 0
    for w in list {
      guard let pid = w[kCGWindowOwnerPID as String] as? pid_t, pids.contains(pid),
            let num = w[kCGWindowNumber as String] as? Int, let layer = w[kCGWindowLayer as String] as? Int,
            (w[kCGWindowAlpha as String] as? Double ?? 1) > 0,
            let b = w[kCGWindowBounds as String], let r = CGRect(dictionaryRepresentation: b as! CFDictionary),
            r.width > 120, r.height > 90 else { continue }
      let f = NSRect(x: r.minX, y: top - r.maxY, width: r.width, height: r.height)
      let p = IcePanel(contentRect: f, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
      p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.hidesOnDeactivate = false
      p.isReleasedWhenClosed = false; p.isMovable = false
      p.collectionBehavior = [.fullScreenAuxiliary, .ignoresCycle]
      p.onThaw = { [weak self, weak s] in if let s { self?.thaw(s) } }
      if let v = IceView(ice: NSRect(origin: .zero, size: f.size)) {
        p.contentView = v; v.wantsLayer = true; v.layer?.cornerRadius = NSScreen.screens.contains { $0.frame.size == f.size } ? 0 : 10; v.layer?.masksToBounds = true
      }
      p.level = NSWindow.Level(rawValue: layer)
      p.order(.above, relativeTo: num)
      s.panels.append(p)
    }
  }

  func say(_ text: String) {
    item.button?.title = " " + text
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in self?.item.button?.title = "" }
  }
  /// Only while a frozen app is in front, so every other app types normally.
  func updateShield() {
    let f = NSWorkspace.shared.frontmostApplication?.processIdentifier
    shield.set(f.map { sessions[$0] != nil } ?? false)
  }
  func refresh() {
    updateShield()
    item.button?.image = NSImage(systemSymbolName: sessions.isEmpty ? "pause.circle" : "snowflake", accessibilityDescription: "Pause")
    item.button?.imagePosition = .imageLeading
  }
  func menuNeedsUpdate(_ m: NSMenu) {
    m.removeAllItems()
    m.addItem(withTitle: "Tap \(PauseKey.current.name) to pause or resume", action: nil, keyEquivalent: "")
    if !sessions.isEmpty { m.addItem(.separator()) }
    for s in sessions.values {
      let i = NSMenuItem(title: "Resume \(s.app.localizedName ?? "app")", action: #selector(resume(_:)), keyEquivalent: "")
      i.target = self; i.representedObject = s; m.addItem(i)
    }
    m.addItem(.separator())
    let st = NSMenuItem(title: "Settings…", action: #selector(settings), keyEquivalent: ""); st.target = self; m.addItem(st)
    m.addItem(withTitle: "Quit (wakes everything)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
  }
  @objc func settings() { welcome.show() }
  @objc func resume(_ i: NSMenuItem) { if let s = i.representedObject as? Session { thaw(s) } }
}

let app = NSApplication.shared, delegate = AppDelegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
