import Foundation
import Testing
import WebIDL

/// webidl2.js's test corpora: `test/syntax/idl` holds IDL that must be accepted, and
/// `test/invalid/idl` holds IDL that must be rejected, with webidl2.js's error message, which
/// names the line, in `test/invalid/baseline`.
@Suite struct WebIDL2CorpusTests {
  /// A valid case passes when it parses without a syntax error.
  @Test func validFilesParse() throws {
    let files = try Suite.files(in: "webidl2.js/test/syntax/idl", suffix: ".webidl")
    try #require(files.count > 50)
    var failing: Set<String> = []
    for file in files {
      let diagnostics = try Self.diagnostics(of: file)
      if !diagnostics.isEmpty {
        failing.insert(file.lastPathComponent)
        print(diagnostics.map(\.description).joined(separator: "\n"))
      }
    }
    let ratchet = Ratchet(name: "webidl2-syntax.txt")
    try ConformanceResult(
      name: "webidl2.js syntax",
      area: .javaScript,
      suite: "webidl2.js",
      path: "test/syntax/idl",
      passing: files.count - failing.count,
      total: files.count,
      upstreamTotal: files.count,
      expectedFailures: try ratchet.expectedFailures().count
    ).write()
    try ratchet.expectHolds(failing: failing, all: files.map(\.lastPathComponent))
  }

  /// An invalid case passes when parsing and validating it gives an error on the line webidl2.js
  /// gives its first error.
  @Test func invalidFilesAreRejectedOnTheSameLine() throws {
    let files = try Suite.files(in: "webidl2.js/test/invalid/idl", suffix: ".webidl")
    try #require(files.count > 50)
    var failing: Set<String> = []
    for file in files {
      let expectedLine = try Self.baselineLine(for: file)
      let fragment = IDLParser(source: try Suite.text(of: file), sourceName: file.lastPathComponent)
        .parse()
      let errors = IDLModel(fragments: [fragment]).errors
      if ProcessInfo.processInfo.environment["WEBIDL_PRINT_DIAGNOSTICS"] != nil {
        print("\(file.lastPathComponent) (line \(expectedLine)):")
        print(errors.map { "  \($0)" }.joined(separator: "\n"))
      }
      let lines = errors.map(
        \.location.line)
      if !lines.contains(expectedLine) {
        failing.insert(file.lastPathComponent)
      }
    }
    let ratchet = Ratchet(name: "webidl2-invalid.txt")
    try ConformanceResult(
      name: "webidl2.js invalid",
      area: .javaScript,
      suite: "webidl2.js",
      path: "test/invalid/idl",
      passing: files.count - failing.count,
      total: files.count,
      upstreamTotal: files.count,
      expectedFailures: try ratchet.expectedFailures().count
    ).write()
    try ratchet.expectHolds(failing: failing, all: files.map(\.lastPathComponent))
  }

  private static func diagnostics(of file: URL) throws -> [IDLDiagnostic] {
    IDLParser(source: try Suite.text(of: file), sourceName: file.lastPathComponent).parse()
      .diagnostics
  }

  /// The line in the first "... at line N ..." of the case's baseline.
  private static func baselineLine(for file: URL) throws -> Int {
    let name = file.deletingPathExtension().lastPathComponent + ".txt"
    let baseline = file.deletingLastPathComponent().deletingLastPathComponent()
      .appending(path: "baseline").appending(path: name)
    let text = try Suite.text(of: baseline)
    let marker = try #require(text.range(of: " at line "))
    let digits = text[marker.upperBound...].prefix { $0.isNumber }
    return try #require(Int(digits))
  }
}
