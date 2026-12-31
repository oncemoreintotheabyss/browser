import ScriptEngineInterface
import Testing

/// The page's checks of its inline styles against its Content Security Policy.
@MainActor
@Suite struct InlineStylePolicyTests {
  private func page(
    _ policy: MarkerStylePolicy, timers: ManualTimers? = nil
  ) -> DocumentPage {
    DocumentPage(
      "inline-style-policy.html", timers: timers, styleDeclarations: FakeStyleDeclarations(),
      inlineStyles: policy)
  }

  @Test func theParsersStylesAreCheckedBeforeTheNextScriptAndFireTheirEventsInTasks() throws {
    let timers = ManualTimers()
    let policy = MarkerStylePolicy()
    let page = page(policy, timers: timers)

    try page.run("inline-style-parsed.js")
    #expect(page.messages == [" lime"])
    timers.runAll()

    #expect(
      policy.asked == [
        ".allowed {}", ".blocked {}", ".blocked-but-nonced {}", "color: blocked", "color: lime",
      ])
    #expect(
      page.messages.dropFirst() == [
        "load allowed-sheet",
        "violation style-src-elem .blocked {} blocked-sheet",
        "error blocked-sheet",
        "load nonced-sheet",
        "violation style-src-attr color: blocked parsed",
      ])
  }

  @Test func aStyleAttributeIsCheckedAsMarkupSetsItAndNotAsTheCSSOMDoes() throws {
    let policy = MarkerStylePolicy()
    let page = page(policy)

    try page.run("inline-style-attributes.js")

    #expect(
      page.messages == [
        "set ", "written blocked too color: blocked too;", "cloned blocked too", "blocked  ",
        "allowed lime",
      ])
    #expect(
      policy.asked.dropFirst(5) == [
        "color: blocked", "color: blocked", "color: blocked", "color: lime",
      ])
    #expect(policy.applied == ["color: blocked too;", "color: blocked too;"])
  }

  @Test func anElementFromADocumentWithoutAWindowIsCheckedAsItArrives() throws {
    let timers = ManualTimers()
    let policy = MarkerStylePolicy()
    let page = page(policy, timers: timers)

    try page.run("inline-style-adopted.js")
    #expect(page.messages == ["there blocked", "here "])
    timers.runAll()

    #expect(page.messages.last == "violation style-src-attr color: blocked")
  }

  @Test func aStyleElementIsCheckedAsItIsConnectedAndAsItsTextChangesAfterThat() throws {
    let policy = MarkerStylePolicy()
    let page = page(policy)

    try page.run("inline-style-elements.js")

    #expect(
      policy.asked.suffix(4) == [".one {}", ".blocked-two {}", ".three {}", ".blocked-nonced {}"])
    #expect(page.messages == ["load .one {}", "error .blocked-two {}", "load .three {}"])
  }

  @Test func theCheckIsToldWhichStylesTheParserSet() throws {
    let policy = MarkerStylePolicy()
    let page = page(policy)

    try page.run("inline-style-elements.js")
    try page.run("inline-style-attributes.js")

    #expect(policy.askedOfParser == Array(policy.asked.prefix(5)))
  }

  @Test func withoutTheChecksNothingIsBlockedAndNoStyleElementFires() throws {
    let timers = ManualTimers()
    let page = DocumentPage(
      "inline-style-policy.html", timers: timers, styleDeclarations: FakeStyleDeclarations())

    try page.run("inline-style-parsed.js")
    timers.runAll()

    #expect(page.messages == ["blocked lime"])
  }
}
