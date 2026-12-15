import Foundation
import Testing

/// The subtests of web-platform-tests' `url/urlencoded-parser.any.js` and
/// `url/urlsearchparams-*.any.js` that need no JavaScript binding, DOM,
/// `FormData`, or Fetch body, ported by hand. The files themselves run whole
/// in `URLSearchParamsPageTests`, which reports them; the ports check this
/// package's `URLSearchParams` directly.
@Suite struct URLSearchParamsConformanceTests {
  static let files = [
    URLEncodedParserSubtests.file,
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

  @Test(arguments: files) func everyPortedSubtestPasses(_ file: WPTFile) {
    #expect(file.subtests.count <= file.upstreamTotal)
    #expect(Set(file.subtests.map(\.name)).count == file.subtests.count)
    for subtest in file.subtests {
      #expect(subtest.passes(), "\(file.name): \(subtest.name)")
    }
  }

  /// Every ported file is a test file of the pinned suite, so a name cannot
  /// drift from upstream unnoticed.
  @Test(arguments: files) func isAnUpstreamFile(_ file: WPTFile) {
    let path = WPTRatchet.suiteFolder.appending(path: "url/\(file.name)").path(
      percentEncoded: false)
    #expect(FileManager.default.fileExists(atPath: path))
  }
}
