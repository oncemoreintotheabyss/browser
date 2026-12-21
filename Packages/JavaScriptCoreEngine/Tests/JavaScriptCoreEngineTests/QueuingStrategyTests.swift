import Testing

@MainActor
@Suite struct QueuingStrategyTests {
  @Test func aStrategyHoldsItsHighWaterMarkAndItsRealmsSizeFunction() throws {
    let page = DocumentPage("bindings.html")
    try page.run("queuing-strategy.js")

    #expect(
      page.messages == [
        "[object ByteLengthQueuingStrategy] 16 5 size 1",
        "[object CountQueuingStrategy] 2 1 true",
        "TypeError RangeError",
      ]
    )
  }
}
