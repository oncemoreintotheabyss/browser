import ScriptEngineInterface
import Testing

@testable import WPTTestharness

@MainActor
@Suite struct PageCookiesTests {
  @Test func aChangeWaitsForItsTask() async {
    let cookies = PageCookies(cookies: LaterCookies())
    var events: [String] = []
    cookies.observeChanges { events.append("changed \($0.changed.map(\.name))") }
    #expect(!cookies.isBusy)

    cookies.set(ScriptCookieInit(name: "a", value: "1")) { _ in events.append("set") }
    await cookies.deliverNext()
    #expect(events == [#"changed ["a"]"#])
    #expect(cookies.isBusy)

    await cookies.deliverNext()
    #expect(events == [#"changed ["a"]"#, "set"])
    #expect(!cookies.isBusy)
  }

  @Test func aChangeMadeWithoutACallIsReportedOnceTheRunYields() async {
    let later = LaterCookies()
    let cookies = PageCookies(cookies: later)
    #expect(await !cookies.yieldToChanges())

    var changes: [ScriptCookieChanges] = []
    cookies.observeChanges { changes.append($0) }
    #expect(await !cookies.yieldToChanges())

    later.set(ScriptCookieInit(name: "a", value: "1")) { _ in }
    var reported = false
    for _ in 0..<10 where !reported { reported = await cookies.yieldToChanges() }
    #expect(reported)
    #expect(changes.isEmpty)

    await cookies.deliverNext()
    #expect(changes == [ScriptCookieChanges(changed: [ScriptCookie(name: "a", value: "1")])])
  }
}
