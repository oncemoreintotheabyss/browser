import Foundation
import JSHeap
import JSInterpreter
import Synchronization

/// One JSONTestSuite file given to `JSON.parse` in a fresh runtime.
///
/// The bytes become the string the way a host decodes a UTF-8 resource
/// (the Encoding Standard's UTF-8 decode, as `Response.json()` does): a
/// leading byte order mark is dropped and each invalid sequence becomes
/// U+FFFD.
struct JSONTestRun {
  /// What `JSON.parse` did with the text.
  enum Outcome: Equatable {
    case parsed
    case syntaxError
    /// It threw something other than a SyntaxError, described.
    case otherError(String)
  }

  /// A run that does not finish within this many loop iterations and calls
  /// is a hang, not a result.
  static let stepLimit = 5_000_000

  let text: String

  init(bytes: Data) {
    let byteOrderMark: [UInt8] = [0xEF, 0xBB, 0xBF]
    let body = bytes.starts(with: byteOrderMark) ? bytes.dropFirst(3) : bytes
    text = String(decoding: body, as: UTF8.self)
  }

  /// Whether `outcome` is right for a file with `expectation`. An `i_` file
  /// has no right answer: finishing at all is enough.
  static func passes(_ expectation: JSONTestCase.Expectation, outcome: Outcome) -> Bool {
    switch expectation {
    case .accept: outcome == .parsed
    case .either: true
    case .reject: outcome == .syntaxError
    }
  }

  /// The names of the files in `cases` whose outcome is wrong, run one
  /// after the other on a thread with a large stack: `JSON.parse` recurses
  /// once per level of nesting.
  static func failures(of cases: [JSONTestCase]) -> [String] {
    let failures = Mutex<[String]>([])
    let done = DispatchSemaphore(value: 0)
    let thread = Thread {
      for testCase in cases {
        let outcome = Self(bytes: testCase.bytes).outcome()
        if !passes(testCase.expectation, outcome: outcome) {
          failures.withLock { $0.append(testCase.name) }
        }
      }
      done.signal()
    }
    thread.stackSize = 64 << 20
    thread.start()
    done.wait()
    return failures.withLock { $0 }
  }

  func outcome() -> Outcome {
    var runtime = JSRuntime()
    runtime.stepLimit = Self.stepLimit
    do {
      let global = JSValue.object(runtime.globalObject())
      let json = try runtime.property("JSON", of: global)
      let parse = try runtime.property("parse", of: json)
      let string = JSValue.string(runtime.heap.makeString(text))
      _ = try runtime.callFunction(parse, this: json, arguments: [string])
      return .parsed
    } catch {
      if Test262Run.constructorName(of: error.value, in: &runtime) == "SyntaxError" {
        return .syntaxError
      }
      return .otherError(Test262Run.describe(error.value, in: &runtime))
    }
  }
}
