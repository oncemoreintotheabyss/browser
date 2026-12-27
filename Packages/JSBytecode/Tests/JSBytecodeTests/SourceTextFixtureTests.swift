import Foundation
import JSBytecode
import Testing

/// Each `.js` file under `Tests/Fixtures/SourceText/` is a Script; the
/// `.sourcetext` file beside it lists every code block compiled from it,
/// depth first, with its [[SourceText]]. Run with
/// `JSBYTECODE_RECORD_FIXTURES=1` to write missing expectations, then read
/// them before committing.
@Suite struct SourceTextFixtureTests {
  static let fixtures = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .appending(path: "Fixtures/SourceText")

  static var sources: [String] {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: fixtures.path)) ?? []
    return names.filter { $0.hasSuffix(".js") }.sorted()
  }

  @Test(arguments: sources)
  func sourceText(_ fileName: String) throws {
    let source = try String(contentsOf: Self.fixtures.appending(path: fileName), encoding: .utf8)
    let actual = Self.listing(of: try JSCompiler.compileScript(source: source), path: "script")
    let expectedURL = Self.fixtures.appending(path: fileName + ".sourcetext")
    guard let expected = try? String(contentsOf: expectedURL, encoding: .utf8) else {
      if ProcessInfo.processInfo.environment["JSBYTECODE_RECORD_FIXTURES"] == "1" {
        try actual.write(to: expectedURL, atomically: true, encoding: .utf8)
        return
      }
      Issue.record("No expected source text for \(fileName)")
      return
    }
    #expect(actual == expected)
  }

  private static func listing(of code: CodeBlock, path: String) -> String {
    let name = String(decoding: code.name, as: UTF16.self)
    let text = code.sourceText.map { String(decoding: $0.codeUnits, as: UTF16.self) }
    var result = "\(path) \(code.kind.rawValue) \"\(name)\"\n\(text ?? "(none)")\n\n"
    for (index, function) in code.functions.enumerated() {
      result += listing(of: function, path: "\(path).\(index)")
    }
    return result
  }
}
