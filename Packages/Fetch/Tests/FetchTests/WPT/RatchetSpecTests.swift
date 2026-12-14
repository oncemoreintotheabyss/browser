import Testing

/// Which spec each web-platform-tests directory's row names, by its shortname in
/// w3c/browser-specs.
@Suite struct RatchetSpecTests {
  @Test func everyDirectoryNotRunYetNamesASpec() {
    for directory in WPTNotRunYetTests.directories {
      #expect(Ratchet.spec(ofDirectory: directory) != nil, "\(directory) names no spec")
    }
  }

  @Test func theCORSDirectoryNamesFetch() {
    #expect(Ratchet.spec(ofDirectory: "cors") == "fetch")
  }

  @Test func theEventSourceDirectoryNamesHTML() {
    #expect(Ratchet.spec(ofDirectory: "eventsource") == "html")
  }

  @Test func theSubresourceIntegrityDirectoryNamesItsCurrentLevel() {
    #expect(Ratchet.spec(ofDirectory: "subresource-integrity") == "sri-2")
  }

  @Test func anUnknownDirectoryNamesNoSpec() {
    #expect(Ratchet.spec(ofDirectory: "css") == nil)
  }
}
