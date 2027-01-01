import Testing

@MainActor
@Suite struct CryptoTests {
  @Test func aPageGetsRandomValuesAndUUIDs() throws {
    let page = DocumentPage("bindings.html")
    try page.run("crypto-random.js")

    #expect(
      page.messages == [
        "[object Crypto] true true",
        "TypeError TypeError",
        "true true",
        "true true 0",
        "nothing nothing nothing nothing nothing nothing nothing",
        "TypeMismatchError TypeMismatchError TypeError TypeError",
        "nothing QuotaExceededError 0",
      ]
    )
  }
}
