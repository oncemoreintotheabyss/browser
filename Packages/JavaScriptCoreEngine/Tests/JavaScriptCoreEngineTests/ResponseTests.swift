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

  @Test func aBodyIsAStreamThatReadingDisturbs() throws {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(),
      url: "https://example.org/dir/page.html")
    try page.run("body-streams.js")

    #expect(
      page.messages == [
        "true true false null",
        "true null TypeError TypeError TypeError",
        "read true 3 true TypeError",
        "texts hi hi true",
        "taken true y x",
        "clone true true true 1,2",
        "guarded ok",
        "bad TypeError",
      ]
    )
  }

  @Test func aConsumedBodysStreamIsLocked() throws {
    let page = DocumentPage("bindings.html", headerRules: FakeHeaderRules())
    try page.run("body-consumed.js")

    #expect(page.messages == ["true true TypeError", "text abc"])
  }

  @Test func blobFormDataAndSearchParamsBodiesCarryTheirTypes() throws {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), forms: PageForms(),
      mimeTypes: PageMIMETypes())
    try page.run("body-kinds.js")

    #expect(
      page.messages == [
        "text/x application/x-www-form-urlencoded;charset=UTF-8 true",
        "text/html a=1+2 \"line\\r\\nbreak\" f.txt text/x \u{e9} TypeError TypeError",
        "data",
      ]
    )
  }

  /// Parameters in any order, quoted or not, and padding after a boundary.
  @Test func formDataReadsThePartsServersWrite() throws {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), forms: PageForms(),
      mimeTypes: PageMIMETypes())
    try page.run("body-multipart.js")

    #expect(
      page.messages == [
        #"form-data;name="a": a=v"#,
        "form-data; name=a: a=v",
        #"Form-Data ; charset=x; NAME="a" ;: a=v"#,
        #"form-data; filename=f.txt; name="a;b": a;b=File f.txt"#,
        "form-data; filename=f.txt: TypeError",
        #"attachment; name="a": TypeError"#,
        #"form-data; name="a" b: TypeError"#,
      ]
    )
  }

  @Test func oneWindowsMethodsReadAnothersBodyIntoObjectsOfItsOwn() throws {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), forms: PageForms(),
      mimeTypes: PageMIMETypes())
    try page.run("frame-body-methods.js")

    #expect(
      page.messages == [
        "true true true text/plain true b true text true true false true true true true true"
      ])
  }

  @Test func withoutFormEncodingsOrAMIMETypeParserFormAndBlobBodiesThrow() throws {
    let page = DocumentPage("bindings.html", headerRules: FakeHeaderRules())
    try page.run("body-without-forms.js")

    #expect(page.messages == ["TypeError TypeError TypeError"])
  }
}
