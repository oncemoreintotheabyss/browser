import Foundation
import JavaScriptCore

/// One run of a test file in a fresh JavaScriptCore context.
final class WPTRun {
  struct Outcome {
    var count: WPTSubtestCount
    var missingGlobals: [String]
  }

  struct MissingResource: Error {
    var name: String
  }

  /// The origin web-platform-tests serves tests from, so `location` looks as tests expect.
  static let origin = "http://web-platform.test:8000/"

  let file: WPTTestFile
  let context: JSContext
  private var reasons: [String] = []

  init(file: WPTTestFile, standIns: [String]) throws {
    self.file = file
    context = JSContext()
    let read: @convention(block) (String) -> String? = { [file] reference in
      file.resolve(reference).flatMap { try? file.text($0) }
    }
    context.setObject(read, forKeyedSubscript: "__wptRead" as NSString)
    context.setObject(Self.origin + file.path, forKeyedSubscript: "__wptLocation" as NSString)
    for name in ["Harness", "Testharness"] {
      try evaluate(Self.resource(name), url: "wptsubtests:\(name).js")
    }
    for name in standIns {
      context.globalObject.setValue(
        context.objectForKeyedSubscript("__wptAnything").call(withArguments: []),
        forProperty: name)
    }
  }

  /// Runs the scripts in order, then the load handlers, then the timers, and reads what they
  /// registered.
  func outcome(of scripts: [WPTScript], _ counter: WPTSubtestCounter) throws -> Outcome {
    for script in scripts {
      guard let source = script.source else {
        reasons.append("did not find \(script.path)")
        continue
      }
      try evaluate(source, url: Self.origin + script.path)
    }
    try evaluate("__wpt.load()", url: "wptsubtests:load")
    var timersFired = 0
    while timersFired < counter.maximumTimers,
      context.evaluateScript("__wpt.runNextTimer()")?.toBool() == true
    {
      timersFired += 1
    }
    let report = context.evaluateScript("__wpt.report()")
    let strings = { (key: String) in report?.forProperty(key)?.toArray() as? [String] ?? [] }
    let allReasons = reasons + strings("reasons")
    let count = WPTSubtestCount(
      names: strings("names"), isExact: allReasons.isEmpty, reasons: allReasons)
    return Outcome(count: count, missingGlobals: strings("missingGlobals"))
  }

  /// Evaluates a script. An exception it throws is noted: a missing global for another run,
  /// anything else as a reason the count is a lower bound.
  private func evaluate(_ source: String, url: String) throws {
    context.exception = nil
    context.evaluateScript(source, withSourceURL: URL(string: url))
    guard let exception = context.exception else { return }
    context.exception = nil
    context.objectForKeyedSubscript("__wptNoteError").call(withArguments: [exception])
    let isReferenceError =
      exception.objectForKeyedSubscript("name")?.toString() == "ReferenceError"
    if !isReferenceError {
      reasons.append("\(url) threw \(exception.toString() ?? "an exception")")
    }
  }

  private static func resource(_ name: String) throws -> String {
    guard let url = Bundle.module.url(forResource: name, withExtension: "js") else {
      throw MissingResource(name: name)
    }
    return try String(contentsOf: url, encoding: .utf8)
  }
}
