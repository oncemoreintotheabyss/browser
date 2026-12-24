import ConformanceRunner
import DOM
import Foundation
import Testing
import TextEncoding

@testable import DocumentLoader

/// web-platform-tests pages that report through JavaScript, ported by hand: each JSON file in
/// `Tests/Fixtures/WPT/` sits at its upstream file's path plus `.json` and lists that file's
/// tests. A case names the page it loads from `Suites/wpt` (the test itself, or the resource
/// its frame loads) and what upstream asserts about it.
@Suite struct WPTPortedTests {
  struct PortedFile: Decodable {
    var upstream: String
    var cases: [Case]
  }

  struct Case: Decodable {
    /// The upstream test's name.
    var name: String

    /// The page loaded, relative to the suite's root.
    var resource: String

    /// The encoding of the parent document, the upstream test page, where upstream loads the
    /// page in a frame. The parent is at the test server's origin.
    var parentEncoding: String?

    /// Whether the frame comes from another origin than its parent (`HTTP_REMOTE_ORIGIN`).
    var isCrossOrigin: Bool?

    var encoding: String?
    var notEncoding: String?

    /// An element (by ID, or else by tag name) whose attribute, or else text, must be `value`.
    var element: String?
    var attribute: String?
    var value: String?
  }

  static let folder = WPTConformance.fixtures.appending(path: "WPT")

  static let files: [URL] = {
    let enumerator = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
    let urls = enumerator?.compactMap { $0 as? URL } ?? []
    return urls.filter { $0.pathExtension == "json" }.sorted { $0.path() < $1.path() }
  }()

  @Test func everyPortedFileIsFound() {
    #expect(Self.files.count >= 20)
  }

  @Test(arguments: files)
  func conformance(file: URL) throws {
    let ported = try JSONDecoder().decode(PortedFile.self, from: Data(contentsOf: file))
    try #require(
      FileManager.default.fileExists(
        atPath: WPTDocument.folder.appending(path: ported.upstream).path()),
      "Suites/wpt is missing: run script/bootstrap"
    )
    let outcomes = ported.cases.map { testCase in
      let passed = (try? Self.passes(testCase)) ?? false
      return (name: testCase.name, outcome: WPTConformance.outcome(passed))
    }
    try WPTConformance.checkPorted(ported.upstream, outcomes: outcomes)
  }

  static func passes(_ testCase: Case) throws -> Bool {
    let parent = testCase.parentEncoding.flatMap { Encoding(label: $0) }.map {
      ParentDocument(encoding: $0, origin: .tuple(WPTDocument.origin))
    }
    let origin = testCase.isCrossOrigin == true ? WPTDocument.remoteOrigin : WPTDocument.origin
    let loaded = try WPTDocument.load(testCase.resource, origin: origin, parent: parent)
    if let expected = testCase.encoding, loaded.encoding != Encoding(label: expected) {
      return false
    }
    if let unexpected = testCase.notEncoding, loaded.encoding == Encoding(label: unexpected) {
      return false
    }
    guard let name = testCase.element else { return true }
    guard let element = WPTDocument.element(name, in: loaded) else { return false }
    let dom = loaded.tree.dom
    let actual =
      testCase.attribute.map { dom.attribute($0, of: element) } ?? dom.textContent(of: element)
    return actual == testCase.value
  }
}
