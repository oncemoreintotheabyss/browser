import Foundation
import Testing

/// The subtests of web-platform-tests' `url/urlencoded-parser.any.js` and
/// `url/urlsearchparams-*.any.js` that need no JavaScript binding, DOM,
/// `FormData`, or Fetch body, ported by hand.
///
/// `urlencoded-parser.any.js` is held to its ratchet here, since its
/// `Request` and `Response` subtests need Fetch's header rules. The
/// `urlsearchparams-*.any.js` files run whole in `URLSearchParamsPageTests`,
/// which reports them; their ports still check this package's
/// `URLSearchParams` directly.
@Suite struct URLSearchParamsConformanceTests {
  static let ratcheted = [
    URLEncodedParserSubtests.file
  ]

  static let checkedDirectly = [
    URLSearchParamsAppendSubtests.file,
    URLSearchParamsConstructorSubtests.file,
    URLSearchParamsDeleteSubtests.file,
    URLSearchParamsForEachSubtests.file,
    URLSearchParamsGetAllSubtests.file,
    URLSearchParamsGetSubtests.file,
    URLSearchParamsHasSubtests.file,
    URLSearchParamsSetSubtests.file,
    URLSearchParamsSizeSubtests.file,
    URLSearchParamsSortSubtests.file,
    URLSearchParamsStringifierSubtests.file,
  ]

  @Test(arguments: ratcheted) func ratchet(_ file: WPTFile) throws {
    #expect(file.subtests.count <= file.upstreamTotal)
    #expect(Set(file.subtests.map(\.name)).count == file.subtests.count)
    try WPTRatchet(file: file).verify()
  }

  @Test(arguments: checkedDirectly) func everyPortedSubtestPasses(_ file: WPTFile) {
    #expect(Set(file.subtests.map(\.name)).count == file.subtests.count)
    for subtest in file.subtests {
      #expect(subtest.passes(), "\(file.name): \(subtest.name)")
    }
  }

  /// Every ported file is a test file of the pinned suite, so a name cannot
  /// drift from upstream unnoticed.
  @Test(arguments: ratcheted + checkedDirectly) func isAnUpstreamFile(_ file: WPTFile) {
    let path = WPTRatchet.suiteFolder.appending(path: "url/\(file.name)").path(
      percentEncoded: false)
    #expect(FileManager.default.fileExists(atPath: path))
  }
}
