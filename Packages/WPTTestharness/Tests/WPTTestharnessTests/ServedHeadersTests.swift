import Foundation
import ScriptEngineInterface
import Testing
import WPTTestharness

/// The headers wptserve would send with a page, from the files beside it.
@Suite struct ServedHeadersTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private func page(_ path: String) -> TestharnessPage {
    TestharnessPage(path: path, root: Self.package.appending(path: "Tests/Fixtures/wpt"))
  }

  @Test func aHeadersFileIsReadAsItIsAfterItsDirectorysFile() {
    #expect(
      page("headers/plain.html").servedHeaders == [
        HeaderEntry(name: "X-Directory", value: "all"),
        HeaderEntry(
          name: "Content-Security-Policy", value: "script-src {{host}}:{{ports[http][0]}}"),
        HeaderEntry(name: "X-Plain", value: "one"),
      ])
  }

  @Test func aSubHeadersFileIsSubstitutedAndSplitAtItsFirstColon() {
    #expect(
      page("headers/substituted.html").servedHeaders == [
        HeaderEntry(name: "X-Directory", value: "all"),
        HeaderEntry(name: "Content-Security-Policy", value: "script-src web-platform.test:8000"),
        HeaderEntry(name: "X-Two", value: "a: b"),
      ])
  }

  @Test func aPageWithNoHeadersFileHasNone() {
    #expect(page("no-headers.html").servedHeaders == [])
  }
}
