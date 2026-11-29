import Foundation
import Darwin

/// A second copy of this app holds the frozen list. If the main app crashes or is force quit,
/// the pipe closes and the copy wakes everything up.
final class Watchdog {
  private let task = Process(), pipe = Pipe()
  init?() {
    task.executableURL = Bundle.main.executableURL
    task.arguments = ["--watchdog"]
    task.standardInput = pipe
    do { try task.run() } catch { return nil }
    signal(SIGPIPE, SIG_IGN)
  }
  func hold(_ procs: [Proc]) -> Bool {
    guard task.isRunning else { return false }
    let line = procs.map { "\($0.pid):\($0.start)" }.joined(separator: ",") + "\n"
    return (try? pipe.fileHandleForWriting.write(contentsOf: Data(line.utf8))) != nil
  }
  static func main() -> Never {
    setsid()
    var held: [Proc] = []
    while let l = readLine() {
      held = l.split(separator: ",").compactMap {
        let a = $0.split(separator: ":"); guard a.count == 2, let p = pid_t(a[0]), let s = Int(a[1]) else { return nil }
        return Proc(pid: p, start: s)
      }
    }
    Freezer.thaw(held)
    exit(0)
  }
}
