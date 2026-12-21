import ConformanceRunner
import Foundation
import Testing

@testable import MIMESniffing

/// web-platform-tests' `mimesniff/sniffing/` tests, which load resources in a browsing context
/// and report through script, ported by hand to `Tests/Fixtures/WPT/`: each case names the
/// resource, the `Content-Type` the test server sends with it (`null` where the test deletes
/// it), and the computed MIME type the assertions imply.
///
/// Fetch runs `mislabeled-binary-resource.tentative.window.js`'s `fetch()` subtest and reports
/// it under this row (#1632), so here that file reports only the subtests ported, and each
/// counts once.
@Suite struct WPTSniffingTests {
  static let partlyRunByFetch =
    "mimesniff/sniffing/mislabeled-binary-resource.tentative.window.js"

  struct PortedFile: Decodable {
    var upstream: String
    var cases: [PortedCase]
  }

  struct PortedCase: Decodable {
    var name: String
    var resource: String
    var contentType: String?
    var computed: String
  }

  @Test(arguments: [
    "html-comment.tentative.window.js",
    "html.window.js",
    "mislabeled-binary-resource.tentative.window.js",
  ])
  func sniffing(fileName: String) async throws {
    let url = WPTConformance.fixtures.appending(path: "WPT/mimesniff/sniffing/\(fileName).json")
    let ported = try JSONDecoder().decode(PortedFile.self, from: Data(contentsOf: url))
    let outcomes = try ported.cases.map { testCase in
      let resource = WPTConformance.suiteFolder.appending(path: testCase.resource)
      let bytes = try Data(contentsOf: resource)
      let metadata = ResourceMetadata(contentType: testCase.contentType)
      let computed = MIMETypeSniffer().computedMIMEType(of: bytes, metadata: metadata)
      let outcome = Outcome.comparing(expected: testCase.computed, actual: computed.essence)
      return (name: testCase.name, outcome: outcome)
    }
    #expect(WPTNotRunYetTests.filesRun.contains(ported.upstream))
    if ported.upstream == Self.partlyRunByFetch {
      try WPTConformance.checkPortedPart(ported.upstream, outcomes: outcomes)
      return
    }
    try await WPTConformance.runPorted(ported.upstream, outcomes: outcomes) { _ in .needsScripting }
  }
}
