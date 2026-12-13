import Testing

/// Which pages a `CheckLayoutRatchet` runs.
struct CheckLayoutRatchetTests {
  @Test func runsThePagesOfTheWholeFolderButNotItsSupportFiles() throws {
    let ratchet = CheckLayoutRatchet(
      name: "fixtures", path: "check-layout", suiteRoot: Fixtures.folder)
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
