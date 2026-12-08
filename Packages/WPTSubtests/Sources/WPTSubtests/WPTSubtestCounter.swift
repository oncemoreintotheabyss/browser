import Foundation

/// Counts the subtests a web-platform-tests file registers, by running it in JavaScriptCore
/// with a stand-in for testharness.js and for the window.
///
/// A global the stand-in does not define stops a script with a `ReferenceError`. The counter
/// then stands in for that global with an object that accepts anything, and runs the file
/// again from the start, until no global is missing.
public struct WPTSubtestCounter: Sendable {
  /// How many times a file may be run again to stand in for globals it is missing.
  public var maximumAttempts = 25

  /// How many timer callbacks one run may fire, which bounds a test that keeps setting timers.
  public var maximumTimers = 10_000

  public init() {}

  public func count(_ file: WPTTestFile) throws -> WPTSubtestCount {
    guard try file.kind() == .testharness else {
      return WPTSubtestCount(names: [file.path], isExact: true)
    }
    let scripts = try file.scripts()
    var standIns: [String] = []
    var outcome = try WPTRun(file: file, standIns: standIns).outcome(of: scripts, self)
    for _ in 1..<maximumAttempts {
      let missing = outcome.missingGlobals.filter { !standIns.contains($0) }
      if missing.isEmpty { return outcome.count }
      standIns += missing
      outcome = try WPTRun(file: file, standIns: standIns).outcome(of: scripts, self)
    }
    var count = outcome.count
    count.isExact = false
    count.reasons.append("still missing globals after \(maximumAttempts) runs")
    return count
  }
}
