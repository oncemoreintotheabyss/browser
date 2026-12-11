import Foundation
import Testing

/// The subtests of web-platform-tests' `url/urlencoded-parser.any.js` and
/// `url/urlsearchparams-*.any.js` that need no JavaScript binding, DOM,
/// `FormData`, Fetch body, or link to a URL, ported by hand.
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

  @Test(arguments: files) func ratchet(_ file: WPTFile) throws {
    #expect(file.subtests.count <= file.upstreamTotal)
    #expect(Set(file.subtests.map(\.name)).count == file.subtests.count)
    try WPTRatchet(file: file).verify()
  }

  /// Every ported file is a test file of the pinned suite, so a name cannot
  /// drift from upstream unnoticed.
  @Test(arguments: files) func isAnUpstreamFile(_ file: WPTFile) {
    let path = WPTRatchet.suiteFolder.appending(path: "url/\(file.name)").path(
      percentEncoded: false)
    #expect(FileManager.default.fileExists(atPath: path))
  }
}
