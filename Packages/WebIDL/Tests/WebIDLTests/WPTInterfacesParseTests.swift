import Foundation
import Testing
import WebIDL

/// Parses every IDL file in web-platform-tests' `interfaces/`, which holds the IDL of every
/// standard. A file that has a syntax error is listed in
/// `Tests/ExpectedFailures/wpt-interfaces-parse.txt`.
@Suite struct WPTInterfacesParseTests {
  @Test func everyFileParses() throws {
    let files = try Suite.files(in: "wpt/interfaces", suffix: ".idl")
    try #require(files.count > 300)
    var failing: Set<String> = []
    var definitionCount = 0
    for file in files {
      let fragment = IDLParser(source: try Suite.text(of: file), sourceName: file.lastPathComponent)
        .parse()
      definitionCount += fragment.definitions.count
      if !fragment.diagnostics.isEmpty {
        failing.insert(file.lastPathComponent)
        print(fragment.diagnostics.map(\.description).joined(separator: "\n"))
      }
    }
    print("wpt/interfaces: \(files.count) files, \(definitionCount) definitions parsed")
    let ratchet = Ratchet(name: "wpt-interfaces-parse.txt")
    try ConformanceResult(
      name: "wpt interfaces parse",
      area: .javaScript,
      suite: "wpt",
      path: "interfaces",
      passing: files.count - failing.count,
      total: files.count,
      upstreamTotal: files.count,
      expectedFailures: try ratchet.expectedFailures().count
    ).write()
    try ratchet.expectHolds(failing: failing, all: files.map(\.lastPathComponent))
  }
}
