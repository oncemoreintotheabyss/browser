import Foundation
import Testing
import WebURL

@testable import HeadlessShell

@Suite struct InputURLTests {
  static let directory = URL(filePath: "/tmp/pages/", directoryHint: .isDirectory)

  static func url(_ argument: String) -> String? {
    InputURL.url(for: argument, in: directory)?.serialized
  }

  @Test func takesHTTPAndHTTPSURLsAsTheyAre() {
    #expect(Self.url("https://example.com/a b") == "https://example.com/a%20b")
    #expect(Self.url("http://example.com") == "http://example.com/")
  }

  @Test func takesAFileURLAsItIs() {
    #expect(Self.url("file:///tmp/page.html") == "file:///tmp/page.html")
  }

  @Test func resolvesARelativePathAgainstTheDirectory() {
    #expect(Self.url("site/index.html") == "file:///tmp/pages/site/index.html")
    #expect(Self.url("../index.html") == "file:///tmp/index.html")
  }

  @Test func takesAnAbsolutePath() {
    #expect(Self.url("/srv/my page.html") == "file:///srv/my%20page.html")
  }

  @Test func takesOtherURLsWithSlashesAsURLsForTheLoaderToRefuse() {
    #expect(Self.url("ftp://example.com/") == "ftp://example.com/")
  }

  @Test func takesAPathWithAColonAsAPath() {
    #expect(Self.url("notes:draft.html") == "file:///tmp/pages/notes:draft.html")
  }
}
