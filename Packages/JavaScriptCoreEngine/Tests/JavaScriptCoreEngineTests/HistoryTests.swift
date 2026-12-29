import Testing

@MainActor
@Suite struct HistoryTests {
  @Test func pushStateAndReplaceStateChangeTheDocumentsURLAndKeepTheState() throws {
    let page = DocumentPage("bindings.html", urls: PageURLs(), url: "https://example.org/a/b.html")
    try page.run("history-push-state.js")

    #expect(
      page.messages == [
        "[object History] true 1 null auto",
        "https://example.org/a/c.html?x#y https://example.org/a/c.html?x#y 2 1 true false",
        "https://example.org/d 2 replaced",
        "https://example.org/d 3 null",
        "manual",
        "TypeError",
      ]
    )
  }

  @Test func aURLThatCannotBeRewrittenToOrAStateThatCannotBeClonedThrows() throws {
    let page = DocumentPage("bindings.html", urls: PageURLs(), url: "https://example.org/a.html")
    try page.run("history-rewrite-errors.js")

    #expect(
      page.messages == [
        "SecurityError SecurityError SecurityError SecurityError SecurityError DataCloneError "
          + "TypeError https://example.org/a.html 1"
      ])
  }

  @Test func withoutAURLParserThereIsNoHistory() throws {
    let page = DocumentPage("bindings.html")
    try page.run("no-history.js")

    #expect(page.messages == ["undefined undefined"])
  }
}
