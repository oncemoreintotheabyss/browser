import Testing

@MainActor
@Suite struct FormDataTests {
  @Test func formDataKeepsAnOrderedListOfStringsAndFiles() throws {
    let page = DocumentPage("bindings.html")
    try page.run("formdata.js")

    #expect(
      page.messages == [
        "1 2 blob text/plain new.txt true true null",
        "a=2&c=\u{fffd} a,c [object FormData] [object FormData Iterator]",
        "a:true c:true",
        "TypeError TypeError TypeError TypeError",
      ]
    )
  }
}
