import AppKit
import Darwin

/// A process plus its start time, so a reused pid is never signalled by mistake.
struct Proc: Hashable { let pid: pid_t; let start: Int }

enum Freezer {
  static func table() -> [(pid: pid_t, ppid: pid_t, start: Int)] {
    var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL], size = 0
    guard sysctl(&mib, 3, nil, &size, nil, 0) == 0 else { return [] }
    size += 64 * MemoryLayout<kinfo_proc>.stride
    var buf = [kinfo_proc](repeating: kinfo_proc(), count: size / MemoryLayout<kinfo_proc>.stride)
    guard sysctl(&mib, 3, &buf, &size, nil, 0) == 0 else { return [] }
    return buf.prefix(size / MemoryLayout<kinfo_proc>.stride).map {
      let t = $0.kp_proc.p_un.__p_starttime
      return ($0.kp_proc.p_pid, $0.kp_eproc.e_ppid, t.tv_sec * 1_000_000 + Int(t.tv_usec))
    }
  }

  /// The app's own process first, then everything it started.
  static func family(of root: pid_t) -> [Proc] {
    let all = table()
    guard let r = all.first(where: { $0.pid == root }) else { return [] }
    var out = [Proc(pid: r.pid, start: r.start)], seen: Set<pid_t> = [root, getpid()], i = 0
    while i < out.count {
      for p in all where p.ppid == out[i].pid && seen.insert(p.pid).inserted { out.append(Proc(pid: p.pid, start: p.start)) }
      i += 1
    }
    return out
  }

  @discardableResult
  static func signal(_ procs: [Proc], _ sig: Int32) -> Bool {
    let now = Dictionary(table().map { ($0.pid, $0.start) }, uniquingKeysWith: { a, _ in a })
    var ok = true
    for p in procs where now[p.pid] == p.start { if kill(p.pid, sig) != 0 { ok = false } }
    return ok
  }

  static func freeze(_ procs: [Proc]) -> Bool {
    if signal(procs, SIGSTOP) { return true }
    thaw(procs)              // never leave an app half frozen
    return false
  }
  /// Helpers wake first so the main process finds them answering.
  static func thaw(_ procs: [Proc]) { signal(procs.reversed(), SIGCONT) }

  static func alive(_ p: Proc) -> Bool { table().contains { $0.pid == p.pid && $0.start == p.start } }
}

/// Apps that must never be frozen: the system, and terminals (their children are the user's work).
enum Guard {
  static let blocked: Set<String> = ["com.googlecode.iterm2", "com.mitchellh.ghostty", "dev.warp.Warp-Stable",
    "net.kovidgoyal.kitty", "org.alacritty", "com.github.wez.wezterm", "com.anthropic.claudefordesktop",
    "com.microsoft.VSCode", "com.valvesoftware.steam", "com.roblox.RobloxPlayer", "com.roblox.RobloxStudio"]
  static func reason(_ app: NSRunningApplication) -> String? {
    let id = app.bundleIdentifier ?? ""
    if app.processIdentifier == getpid() { return "That's me." }
    if id.hasPrefix("com.apple.") { return "macOS apps can't be paused." }
    if id.hasPrefix("com.roblox.") { return "Roblox is online, so pausing would disconnect you." }
    if blocked.contains(id) { return "\(app.localizedName ?? "This app") can't be paused safely." }
    return nil
  }
}
