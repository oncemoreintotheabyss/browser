import Foundation
import Testing

@testable import MIMESniffing

/// web-platform-tests' `mimesniff/sniffing/` tests, which load resources in a browsing context
/// and report through script, ported by hand to `Tests/Fixtures/WPT/`: each case names the
/// resource, the `Content-Type` the test server sends with it (`null` where the test deletes
/// it), and the computed MIME type the assertions imply.
@Suite struct WPTSniffingTests {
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
  func sniffing(fileName: String) throws {
    let url = Ratchet.fixtures.appending(path: "WPT/mimesniff/sniffing/\(fileName).json")
    let ported = try JSONDecoder().decode(PortedFile.self, from: Data(contentsOf: url))
    let outcomes = try ported.cases.map { testCase in
      let resource = Ratchet.suites.appending(path: "wpt/\(testCase.resource)")
      let bytes = try Data(contentsOf: resource)
      let metadata = ResourceMetadata(contentType: testCase.contentType)
      let computed = MIMETypeSniffer().computedMIMEType(of: bytes, metadata: metadata)
      return (name: testCase.name, passed: computed.essence == testCase.computed)
    }
    #expect(WPTNotRunYetTests.filesRun.contains(ported.upstream))
    let upstreamTotal = try WPTNotRunYetTests.upstreamTotal(of: ported.upstream)
    try Ratchet(upstreamPath: "wpt/\(ported.upstream)", upstreamTotal: upstreamTotal)
      .check(outcomes)
  }
}
