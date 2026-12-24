import ConformanceRunner
import MIMESniffing
import Testing
import WPTSubtests
import WebURL

@testable import WebSecurity

/// web-platform-tests' `x-frame-options/` files, ported to `XFrameOptionsFixture` and run frame by
/// frame as HTML's navigation does: a frame is shown when its response passes CSP's
/// `frame-ancestors` check and the `X-Frame-Options` check against the documents above it.
/// Each file is reported under its own path, its cases matched to upstream's by name.
@Suite struct XFrameOptionsConformanceTests {
  static let top = WebURL("http://web-platform.test:8000/x-frame-options/test.html")!
  static let origins = [
    "cross": WebURL("http://www.web-platform.test:8000/x-frame-options/support/xfo.py")!,
    "same": WebURL("http://web-platform.test:8000/x-frame-options/support/xfo.py")!,
  ]

  static let paths = (try? XFrameOptionsFixture.load())?.groups.map(\.file) ?? []

  @Test func portsEveryFile() {
    #expect(Self.paths.count == 6)
  }

  @Test(arguments: paths)
  func runsAFile(path: String) throws {
    let fixture = try XFrameOptionsFixture.load()
    let group = try #require(fixture.groups.first { $0.file == path })
    let outcomes = group.cases.map { testCase in
      let outcome: ConformanceRunner.Outcome =
        Self.loads(testCase.frames) == testCase.loads
        ? .pass : .fail(expected: "\(testCase.loads)", actual: "\(!testCase.loads)")
      return (name: testCase.name, outcome: outcome)
    }
    let file = WPTTestFile(
      path: path, suiteFolder: WPTNotRunYetTests.suiteFolder,
      fetchedFolders: WPTNotRunYetTests.fetchedFolders)
    let matched = try WPTPortedFile(file: file).matched(outcomes, notPorted: .other("not ported"))
    #expect(matched.unknownNames == [])
    try Ratchet(name: "wpt x-frame-options", suite: "wpt", path: path).check(matched.results)
  }

  /// Whether every frame, outermost first, is shown in the one above it.
  static func loads(_ frames: [XFrameOptionsFixture.Frame]) -> Bool {
    var containers = [top.origin]
    for frame in frames {
      guard let url = origins[frame.origin] else { return false }

      let list = CSPList(
        contentSecurityPolicy: frame.csp.map { [$0] } ?? [],
        contentSecurityPolicyReportOnly: [], responseURL: url)
      // Fetch's "get": the field lines joined, then split.
      let values =
        frame.xFrameOptions.isEmpty
        ? nil : MIMEType.splitHeaderValue(frame.xFrameOptions.joined(separator: ", "))
      let framed =
        !list.shouldBlockNavigationResponse(at: url, ancestorOrigins: containers).isBlocked
        && XFrameOptions.allowsFraming(
          values: values, cspList: list, destinationOrigin: url.origin,
          containerOrigins: containers)
      guard framed else { return false }

      containers.insert(url.origin, at: 0)
    }
    return true
  }
}
