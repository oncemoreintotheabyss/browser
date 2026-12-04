import Foundation
import Testing

@testable import HeadlessShell

/// Each fixture HTML file printed with a set of options, compared with the recorded output
/// next to it in `Tests/Fixtures/`.
@Suite struct TreeDumpTests {
  static let fixtures = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  static func render(_ input: String, _ arguments: [String] = []) throws -> String {
    let options = try Options(arguments: arguments)
    let html = try #require(HeadlessShell.readInput(at: fixtures.appending(path: input).path()))
    return TreeDump(options: options).render(html)
  }

  static func expected(_ name: String) throws -> String {
    try String(contentsOf: fixtures.appending(path: name), encoding: .utf8)
  }

  @Test func printsAnOutline() throws {
    #expect(try Self.render("greeting.html") == Self.expected("greeting.outline.txt"))
  }

  @Test func printsTheHTML5LibFormat() throws {
    let output = try Self.render("greeting.html", ["--format", "html5lib"])

    #expect(output == (try Self.expected("greeting.html5lib.txt")))
  }

  @Test func parsesNoscriptAsTextWithScripting() throws {
    let output = try Self.render("greeting.html", ["--scripting", "on"])

    #expect(output == (try Self.expected("greeting.scripting.outline.txt")))
  }

  @Test func printsTheDocumentMode() throws {
    #expect(try Self.render("quirks.html") == Self.expected("quirks.outline.txt"))
  }

  @Test func parsesAFragmentInAContext() throws {
    let output = try Self.render("table-rows.html", ["--fragment", "table"])

    #expect(output == (try Self.expected("table-rows.outline.txt")))
  }
}
