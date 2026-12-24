import ConformanceRunner
import Testing

/// Which pages a `CheckLayoutRatchet` runs.
struct CheckLayoutRatchetTests {
  @Test func runsThePagesOfTheWholeFolderButNotItsSupportFiles() throws {
    let fixtures = PackageFolders(containing: #filePath).fixtures
    let ratchet = CheckLayoutRatchet(name: "fixtures", path: "check-layout", suiteRoot: fixtures)
    #expect(
      try ratchet.pages() == [
        "checks-only.html",
        "handler-changes-page.html",
        "images.html",
        "nested/nested-page.html",
        "no-checks.html",
        "script-changes-page.html",
        "script-file.html",
      ])
  }
}
