import Testing

@MainActor
@Suite struct URLSearchParamsTests {
  @Test func searchParamsParseAndSerializeTheURLEncodedFormat() throws {
    let page = DocumentPage("bindings.html", forms: PageForms())
    try page.run("url-search-params.js")

    #expect(
      page.messages == [
        "4 1 1,\u{e9} x y \"\" true false null",
        "b=2&a=%C3%A9&c=&d=%7E+%26%3D%C3%A9* [object URLSearchParams Iterator]",
        "a,b,c,d",
        "x=1&y=2 p=q&r=3 ",
        "TypeError TypeError TypeError",
        "[[\"\u{FFFD}x\",\"3\"],[\"xx\",\"2\"]]",
      ]
    )
  }

  @Test func withoutFormEncodingsThereIsNoURLSearchParamsClass() throws {
    let page = DocumentPage("bindings.html")
    try page.run("no-url-search-params.js")

    #expect(page.messages == ["undefined"])
  }
}
