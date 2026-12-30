import Foundation
import Testing

@testable import FetchTestSupport

/// `Suites/wpt` shows only the folders `script/bootstrap` fetches, though the checkout behind
/// it is a cache every package fetches folders into: a page, a count, and wptserve, which all
/// read `Suites/wpt`, then never depend on what other packages fetched (#3787).
struct SuiteFolderTests {
  @Test func suiteLinksToAFolderOfThisPackageNotTheSharedCheckout() throws {
    let suite = Fixtures.suites.appending(path: "wpt").resolvingSymlinksInPath()
    let folders = Fixtures.suites.resolvingSymlinksInPath()
    #expect(suite.path.hasPrefix(folders.path + "/"), "run script/bootstrap")
  }

  @Test(arguments: [
    "common", "fetch", "images", "service-workers/service-worker/resources", "tools",
  ])
  func aFetchedFolderIsThere(folder: String) throws {
    let path = Fixtures.suites.appending(path: "wpt/\(folder)").path(percentEncoded: false)
    #expect(try !FileManager.default.contentsOfDirectory(atPath: path).isEmpty)
  }

  /// Git's sparse checkout also brings the files beside a fetched folder and those above it.
  @Test func filesBesideAFetchedFolderAreNotThere() throws {
    let path = Fixtures.suites.appending(path: "wpt/service-workers/service-worker")
      .path(percentEncoded: false)
    #expect(try FileManager.default.contentsOfDirectory(atPath: path) == ["resources"])
  }
}
