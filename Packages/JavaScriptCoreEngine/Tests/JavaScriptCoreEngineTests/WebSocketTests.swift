import Testing

@MainActor
@Suite struct WebSocketTests {
  @Test func aSocketOpensSendsReceivesAndClosesThroughThePage() throws {
    let timers = ManualTimers()
    let page = DocumentPage(
      "bindings.html", timers: timers, urls: PageURLs(), webSockets: EchoWebSockets())
    try page.run("web-socket.js")
    timers.runAll()

    #expect(
      page.messages == [
        "[object WebSocket] ws://echo.example/chat?x 0  blob 1",
        "open 1 chat | message hello ws://echo.example | message 1,2,3 ws://echo.example"
          + " | close 1000 done true 3 true",
      ]
    )
  }

  @Test func theConstructorAndMethodsCheckTheirArgumentsAndABlockedSocketFails() throws {
    let timers = ManualTimers()
    let page = DocumentPage(
      "bindings.html", timers: timers, urls: PageURLs(), webSockets: EchoWebSockets())
    try page.run("web-socket-errors.js")
    timers.runAll()

    #expect(
      page.messages == [
        "TypeError SyntaxError SyntaxError SyntaxError SyntaxError",
        "InvalidStateError InvalidAccessError SyntaxError",
        "violation connect-src ws://blocked/",
        "error 3",
        "close 1006 false 3",
      ]
    )
  }

  @Test func withoutThePagesNetworkEverySocketFails() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers, urls: PageURLs())
    try page.run("web-socket-errors.js")
    timers.runAll()

    #expect(page.messages.suffix(2) == ["error 3", "close 1006 false 3"])
  }
}
