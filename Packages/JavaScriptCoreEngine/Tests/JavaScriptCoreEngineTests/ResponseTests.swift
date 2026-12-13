import Testing

@MainActor
@Suite struct ResponseTests {
  @Test func responsesHoldAStatusHeadersAndABodyReadOnce() throws {
    let page = DocumentPage("bindings.html", headerRules: FakeHeaderRules())
    try page.run("response.js")

    #expect(
      page.messages == [
        "201 true Made text/plain;charset=UTF-8 1 false [object Response]",
        "null 200 error 0",
        "RangeError TypeError TypeError TypeError",
        "text h\u{e9}llo true",
        "json 1 application/json",
      ]
    )
  }
}
