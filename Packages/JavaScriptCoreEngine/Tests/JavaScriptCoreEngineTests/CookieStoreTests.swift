import ScriptEngineInterface
import Testing

@MainActor
@Suite struct CookieStoreTests {
  private func makePage(cookies: FakeCookieStore?) -> DocumentPage {
    DocumentPage("bindings.html", cookieStore: cookies, url: "https://example.org/dir/page.html")
  }

  @Test func theMethodsSettleWithWhatThePageAnswers() throws {
    let page = makePage(cookies: FakeCookieStore())
    try page.run("cookie-store.js")

    #expect(
      page.messages == [
        "object [object CookieStore] true true function",
        "constructor TypeError",
        #"get {"name":"a","value":"1"} null"#,
        #"get options {"name":"b","value":"2"}"#,
        #"getAll [{"name":"a","value":"1"},{"name":"b","value":"2"},{"name":"c","value":"\#u{FFFD}"}]"#,
        "set TypeError The name is empty.",
        "delete SecurityError",
        "required TypeError",
        "enum TypeError",
        "double TypeError",
        "one string TypeError",
        "no arguments TypeError",
        "onchange function",
      ])
  }

  @Test func theArgumentsCrossConverted() throws {
    let cookies = FakeCookieStore()
    try makePage(cookies: cookies).run("cookie-store.js")

    #expect(cookies.sets.count == 4)
    #expect(cookies.sets[0] == ScriptCookieInit(name: "a", value: "1"))
    #expect(
      cookies.sets[1]
        == ScriptCookieInit(
          name: "b", value: "2", expires: 5000, domain: "example.org", path: "/dir",
          sameSite: "lax", partitioned: true))
    #expect(cookies.sets[2] == ScriptCookieInit(name: "c", value: "\u{FFFD}", maxAge: 2))
    #expect(
      cookies.queries == [
        CookieStoreQuery(name: "a"), CookieStoreQuery(name: "missing"),
        CookieStoreQuery(name: "b", url: "page.html"), CookieStoreQuery(),
      ])
    #expect(
      cookies.deletions == [
        ScriptCookieDeletion(name: "a"), ScriptCookieDeletion(name: "b", path: "/dir"),
        ScriptCookieDeletion(name: "secret"),
      ])
  }

  @Test func aChangeOfTheCookiesFiresAtTheCookieStore() throws {
    let cookies = FakeCookieStore()
    let page = makePage(cookies: cookies)
    try page.run("cookie-change-listeners.js")
    cookies.report(
      ScriptCookieChanges(
        changed: [ScriptCookie(name: "a", value: "1"), ScriptCookie(name: "", value: "🔵")],
        deleted: ["b"]))
    cookies.report(ScriptCookieChanges(deleted: ["a"]))

    #expect(
      page.messages == [
        "handler [object CookieChangeEvent] change true true true",
        #"changed [{"name":"a","value":"1"},{"name":"","value":"🔵"}] deleted [{"name":"b"}]"#,
        "frozen true true same true true value false",
        "after the handler",
        "listener change",
        "handler [object CookieChangeEvent] change true true true",
        #"changed [] deleted [{"name":"a"}]"#,
        "frozen true true same true true value false",
        "after the handler",
        "listener change",
      ])
  }

  @Test func aCookieChangeEventIsConstructedFromItsLists() throws {
    let page = makePage(cookies: FakeCookieStore())
    try page.run("cookie-change-event.js")

    #expect(
      page.messages == [
        "defaults change [] [] false false",
        #"lists [{"name":"a","value":"1"},{"name":"b"}] [{"value":"�"}] true"#,
        "no type TypeError",
        "null list TypeError",
        "string list TypeError",
        "string item TypeError",
        "getter TypeError",
      ])
  }

  @Test func aRealmThatIsGoneHearsNoChange() throws {
    let cookies = FakeCookieStore()
    var page: DocumentPage? = makePage(cookies: cookies)
    try page?.run("cookie-change-listeners.js")
    page = nil
    cookies.report(ScriptCookieChanges(deleted: ["a"]))
  }

  @Test func theMethodsAreAsWebIDLDefinesThem() throws {
    let page = makePage(cookies: FakeCookieStore())
    try page.run("cookie-store-idl.js")

    #expect(
      page.messages == [
        "lengths 0 0 1 1",
        "getter get cookieStore TypeError",
        "getter without a receiver true",
        "get rejects TypeError",
        "getAll rejects TypeError",
        "set rejects TypeError",
        "delete rejects TypeError",
      ])
  }

  @Test func aRealmWithoutCookiesHasNoCookieStore() throws {
    let page = makePage(cookies: nil)
    try page.run("no-cookie-store.js")

    #expect(page.messages == ["undefined undefined undefined"])
  }
}
