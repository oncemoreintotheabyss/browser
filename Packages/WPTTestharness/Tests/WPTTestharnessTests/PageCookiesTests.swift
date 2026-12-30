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
}
