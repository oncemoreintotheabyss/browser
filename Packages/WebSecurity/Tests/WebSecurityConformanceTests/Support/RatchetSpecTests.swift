import Testing

/// Which spec each row names, by its shortname in w3c/browser-specs.
@Suite struct RatchetSpecTests {
  /// browser-specs lists no spec for HTTPS upgrades.
  @Test func everyDirectoryButHTTPSUpgradesNamesASpec() {
    for directory in WPTNotRunYetTests.directories where directory != "https-upgrades" {
      #expect(Ratchet.spec(ofDirectory: directory) != nil, "\(directory) names no spec")
    }
    #expect(Ratchet.spec(ofDirectory: "https-upgrades") == nil)
  }

  @Test func aWPTFileNamesItsDirectorysSpec() {
    let ratchet = Ratchet(
      name: "wpt content-security-policy", suite: "wpt",
      path: "content-security-policy/generic/a.html")

    #expect(ratchet.spec == "CSP3")
  }

  @Test func theXFrameOptionsDirectoryNamesHTML() {
    #expect(Ratchet.spec(ofDirectory: "x-frame-options") == "html")
  }

  @Test func structuredFieldTestsNameNoSpec() {
    let ratchet = Ratchet(
      name: "structured-field-tests", suite: "structured-field-tests", path: "list.json")

    #expect(ratchet.spec == nil)
  }
}
