import Testing

/// Which spec each of this package's rows names, by its shortname in w3c/browser-specs.
@Suite struct RatchetSpecTests {
  @Test func httpStateNamesTheCookieDraft() {
    let ratchet = Ratchet(name: "http-state parser", suite: "http-state", path: "tests/data/parser")

    #expect(ratchet.spec == "rfc6265bis")
  }

  @Test func theWPTCookiesFolderNamesTheCookieDraft() {
    let ratchet = Ratchet(name: "wpt cookies", suite: "wpt", path: "cookies/path/match.html")

    #expect(ratchet.spec == "rfc6265bis")
  }

  @Test func theWPTCookieStoreFolderNamesTheCookieStoreAPI() {
    let ratchet = Ratchet(name: "wpt cookiestore", suite: "wpt", path: "cookiestore/a.any.js")

    #expect(ratchet.spec == "cookiestore")
  }

  @Test func theWPTStorageAccessFolderNamesTheStorageAccessAPI() {
    let ratchet = Ratchet(
      name: "wpt storage-access-api", suite: "wpt", path: "storage-access-api/a.html")

    #expect(ratchet.spec == "storage-access")
  }

  /// browser-specs has no entry for the Public Suffix List.
  @Test func thePublicSuffixListNamesNoSpec() {
    let ratchet = Ratchet(
      name: "publicsuffix-list", suite: "publicsuffix-list", path: "tests/tests.txt")

    #expect(ratchet.spec == nil)
  }
}
