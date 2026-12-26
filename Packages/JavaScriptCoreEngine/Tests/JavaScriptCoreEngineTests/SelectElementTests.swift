import Testing

/// `select`, `option`, and `datalist`: their options, selectedness, and the select's indexed
/// setter.
///
/// https://html.spec.whatwg.org/multipage/form-elements.html#the-select-element
@MainActor
@Suite struct SelectElementTests {
  @Test func aSelectReadsItsOptionsAndTheirSelectednessFromTheTree() throws {
    let page = DocumentPage("selects.html")
    try page.run("select-options.js")

    #expect(
      page.messages == [
        #"select-one 3 3 1 Medium size "Medium size" 1 false order size"#,
        "[object HTMLOptionsCollection] true true true null 1",
        "select-multiple 0 cheese cheese,olive 3 true 0",
        "1 One The one Pick One",
        "2 red blue",
        "size,Medium size toppings,cheese toppings,olive",
      ])
  }

  @Test func scriptsChangeASelectsOptionsAndWhichAreSelected() throws {
    let page = DocumentPage("selects.html")
    try page.run("select-changes.js")

    #expect(
      page.messages == [
        "0 true false true",
        "1 false",
        #"-1 """#,
        "l",
        "Extra x true false true true",
        "4 0 true 0",
        "3 0 null",
        #"5 "" true"#,
        "2 Medium size l",
        #"3 """#,
        #"TypeError TypeError true ["0","1","2"] TypeError true"#,
        "select-multiple 2",
        "null TypeError",
      ])
  }
}
