import DocumentLoader
import Foundation
import Testing
import WebURL

@testable import HeadlessShell

/// Each fixture HTML file loaded from its `file` URL and printed with a set of options,
/// compared with the recorded output next to it in `Tests/Fixtures/`.
@Suite struct TreeDumpTests {
  static let fixtures = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  static func render(_ input: String, _ arguments: [String] = []) async throws -> String {
    let options = try Options(arguments: arguments)
    let path = fixtures.appending(path: input).path()
    let (response, isLocal) = try await HeadlessShell.readInput(at: path)
    return try TreeDump(options: options).render(response, isLocal: isLocal)
  }

  static func expected(_ name: String) throws -> String {
    try String(contentsOf: fixtures.appending(path: name), encoding: .utf8)
  }

  @Test func printsAnOutline() async throws {
    #expect(try await Self.render("greeting.html") == Self.expected("greeting.outline.txt"))
  }

  @Test func printsTheHTML5LibFormat() async throws {
    let output = try await Self.render("greeting.html", ["--format", "html5lib"])

    #expect(output == (try Self.expected("greeting.html5lib.txt")))
  }

  @Test func parsesNoscriptAsTextWithScripting() async throws {
    let output = try await Self.render("greeting.html", ["--scripting", "on"])

    #expect(output == (try Self.expected("greeting.scripting.outline.txt")))
  }

  @Test func printsTheDocumentMode() async throws {
    #expect(try await Self.render("quirks.html") == Self.expected("quirks.outline.txt"))
  }

  @Test func parsesAFragmentInAContext() async throws {
    let output = try await Self.render("table-rows.html", ["--fragment", "table"])

    #expect(output == (try Self.expected("table-rows.outline.txt")))
  }

  @Test func decodesWithTheEncodingAMetaDeclares() async throws {
    #expect(try await Self.render("koi8-r.html") == Self.expected("koi8-r.outline.txt"))
  }

  @Test func detectsUTF8InALocalFile() async throws {
    #expect(try await Self.render("utf-8.html") == Self.expected("utf-8.outline.txt"))
  }

  @Test func fallsBackToWindows1252() async throws {
    let output = try await Self.render("windows-1252.html")

    #expect(output == (try Self.expected("windows-1252.outline.txt")))
  }

  @Test func refusesAFileThatIsNotHTML() async throws {
    await #expect(
      throws: LoadingError.unsupportedMIMEType(MIMEType(type: "text", subtype: "plain"))
    ) {
      try await Self.render("greeting.html5lib.txt")
    }
  }

  @Test func reportsAMissingFile() async throws {
    await #expect(throws: LoadingError.self) {
      try await Self.render("missing.html")
    }
  }

  @Test func exitStatusesFollowSysexits() {
    #expect(HeadlessShell.status(for: .unreadableFile(path: "x")) == 66)
    #expect(HeadlessShell.status(for: .transportFailed(message: "x")) == 69)
  }
}
