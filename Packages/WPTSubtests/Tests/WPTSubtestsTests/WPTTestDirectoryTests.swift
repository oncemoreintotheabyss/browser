import Foundation
import Testing
import WPTSubtests

@Suite struct WPTTestDirectoryTests {
  let directory = WPTTestDirectory(path: "example", suiteFolder: WPTSubtestCounterTests.suiteFolder)

  @Test func findsTheTestsAsTheManifestDoes() throws {
    #expect(
      try directory.testFiles().map(\.path) == [
        "example/__prefixed.window.js",
        "example/data.any.js",
        "example/markup.html",
        "example/missing-global.window.js",
        "example/missing-script.any.js",
        "example/nested/deeper.window.js",
        "example/page.html",
        "example/reftest.html",
        "example/sync.any.js",
        "example/xml-reftest.xml",
      ])
  }

  @Test func countsEveryTestFileOnce() throws {
    let counts = try directory.subtestCounts()

    #expect(counts.count == 10)
    #expect(counts["example/xml-reftest.xml"]?.count == 1)
    #expect(counts["example/reftest.html"]?.count == 1)
    #expect(counts["example/nested/deeper.window.js"]?.names == ["a test in a nested folder"])
  }

  @Test func itsFilesReadOnlyFromTheFetchedFolders() throws {
    let fetched = WPTTestDirectory(
      path: "example", suiteFolder: WPTSubtestCounterTests.suiteFolder,
      fetchedFolders: ["example"])
    let counts = try fetched.subtestCounts()

    #expect(counts["example/data.any.js"]?.isExact == false)
    #expect(counts["example/sync.any.js"]?.isExact == true)
  }
}
