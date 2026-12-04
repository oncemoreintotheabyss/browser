import Foundation
import Synchronization

@testable import WebSecurity

/// A clock set by hand.
final class ManualClock: HSTSClock {
  private let time: Mutex<Date>

  init(_ start: Date = Date(timeIntervalSince1970: 1_700_000_000)) {
    time = Mutex(start)
  }

  func now() -> Date {
    time.withLock { $0 }
  }

  func advance(by seconds: TimeInterval) {
    time.withLock { $0 = $0.addingTimeInterval(seconds) }
  }
}

/// A new, empty folder for one test's database, removed when the last reference goes away.
final class TemporaryDirectory: Sendable {
  let url: URL

  init() throws {
    url = FileManager.default.temporaryDirectory
      .appending(path: "WebSecurityTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
  }

  deinit {
    try? FileManager.default.removeItem(at: url)
  }

  var databaseURL: URL {
    url.appending(path: "HSTS.sqlite")
  }
}
