import DOM
import Testing

@MainActor
@Suite struct DocumentMembersTests {
  @Test func aDocumentGivesItsReadinessBaseURLDomainAndCollections() throws {
    let page = DocumentPage(
      "document-members.html", urls: PageURLs(), url: "https://example.org:8443/dir/page.html")
    page.host.tree.dom.setOrigin(
      .tuple("https://example.org:8443"), of: try #require(page.host.document))

    try page.run("document-members.js")

    #expect(
      page.messages == [
        "complete complete",
        "https://example.org:8443/dir/page.html https://example.org:8443/dir/page.html "
          + "https://example.org:8443/dir/page.html",
        "example.org true",
        "SecurityError",
        "example.org",
        "true 2 first second",
        "1 picture",
        "2 anchor region",
        "2",
      ])
  }
}
