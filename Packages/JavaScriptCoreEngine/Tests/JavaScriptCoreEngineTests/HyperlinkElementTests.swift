import Testing

@MainActor
@Suite struct HyperlinkElementTests {
  private func hyperlinksPage() -> DocumentPage {
    DocumentPage(
      "hyperlinks.html", headerRules: FakeHeaderRules(), urls: PageURLs(),
      url: "https://example.org/dir/page.html", baseURLs: PageBaseURLs())
  }

  @Test func aAndAreaReadTheirURLParsedAgainstTheDocumentBaseURL() throws {
    let page = hyperlinksPage()

    try page.run("hyperlink-attributes.js")

    let guide = "https://example.org/dir/assets/guide/intro.html?lang=en#install"
    let region = "https://user:secret@example.com:8080/maps/world?zoom=2#europe"
    #expect(
      page.messages == [
        "true \(guide) \(guide)",
        #"https://example.org https: example.org example.org "" /dir/assets/guide/intro.html ?lang=en #install"#,
        "true user secret example.com:8080 8080 ?zoom=2 #europe \(region)",
        #"["","",":","","","","",""]"#,
        #"["https://a b/",":","",""]"#,
      ])
  }

  @Test func aSetterChangesOnePartOfTheURLAndWritesItToHref() throws {
    let page = hyperlinksPage()

    try page.run("hyperlink-setters.js")

    #expect(
      page.messages == [
        "https://example.org/reference/api.html?q=links#top",
        "http://docs.example:8443/reference/api.html?q=links#top",
        "http://reader@docs.example/reference/api.html?q=links#top",
        "mailto:someone@example.com",
        "../index.html https://example.org/dir/index.html",
        "false",
        "https://a b/",
      ])
  }

  @Test func aAndAreaReflectTheirAttributes() throws {
    let page = hyperlinksPage()

    try page.run("hyperlink-reflected-attributes.js")

    #expect(
      page.messages == [
        #"_blank intro.html noopener external 2 external en text/html origin "Read the guide""#,
        #"nofollow "https://example.org/ping \#u{FFFD}" "" intro ["","","",""]"#,
        "Write to us 0",
        #"Europe rect 0,0,10,10 true "" 0"#,
        "false true",
        "true function true",
      ])
  }

  /// The supported tokens are the link types the user agent processes on the element, and the
  /// bindings process none of `noopener`, `noreferrer`, and `opener` yet.
  @Test func relListSupportsNoTokenWithoutThrowing() throws {
    let page = hyperlinksPage()

    try page.run("hyperlink-rel-supports.js")

    #expect(page.messages == ["false false false false false", "true"])
  }
}
