import Testing

@MainActor
@Suite struct SanitizerTests {
  @Test func sanitizersConvertTheirDictionariesForThePage() throws {
    let sanitizing = RecordingSanitizing()
    let page = DocumentPage("bindings.html", sanitizing: sanitizing)

    try page.run("sanitizer.js")

    let safeDefault = #"{"comments":false,"elements":[{"name":"p","namespace":"html"}]}"#
    let configured =
      #"{"dataAttributes":false,"elements":[{"name":"div","namespace":null},"#
      + #"{"name":"a","namespace":"http://www.w3.org/1999/xhtml","#
      + #""attributes":[{"name":"href","namespace":null}],"removeAttributes":[]}],"#
      + #""processingInstructions":[{"target":"xml-stylesheet"},{"target":"php"}],"#
      + #""removeAttributes":[{"name":"onclick","namespace":null},"#
      + #"{"name":"href","namespace":"urn:x"}]}"#
    let methods =
      "get,allowElement,removeElement,replaceElementWithChildren,allowProcessingInstruction,"
      + "removeProcessingInstruction,allowAttribute,removeAttribute,setComments,"
      + "setDataAttributes,setJavascriptURLs,removeUnsafe"
    #expect(
      page.messages == [
        safeDefault + " " + safeDefault,
        configured,
        "TypeError TypeError TypeError TypeError TypeError TypeError",
        Array(repeating: "true", count: 11).joined(separator: " "),
        methods + " 0",
      ])
    #expect(
      sanitizing.calls == [
        "allowElement b|-c",
        "removeElement i",
        "replaceElementWithChildren span|http://www.w3.org/1999/xhtml",
        "allowAttribute lang|",
        "removeAttribute style",
        "allowProcessingInstruction t",
        "removeProcessingInstruction u",
        "setComments true",
        "setDataAttributes false",
        "setJavascriptURLs true",
        "removeUnsafe ",
      ])
  }

  @Test func setHTMLAndParseHTMLParseWithThePagesSanitizerConfiguration() throws {
    let sanitizing = RecordingSanitizing()
    let page = DocumentPage("bindings.html", sanitizing: sanitizing)

    try page.run("set-html.js")

    #expect(
      page.messages == [
        "abce<i>f</i> 2",
        "<p>1</p>",
        "<s>2</s>",
        #"<script>1</script><i onclick="x">2</i>"#,
        "<p>1</p>",
        "0 1",
        "0",
        "<p>1</p> true",
        #"<p onclick="x">1</p>"#,
        "TypeError TypeError TypeError TypeError",
      ])
    #expect(sanitizing.calls.filter { $0.hasPrefix("parserConfiguration") }.count == 6)
  }

  @Test func theHTMLInsertionMethodsParseInTheirContextAndInsertInPlace() throws {
    let page = DocumentPage("bindings.html", sanitizing: RecordingSanitizing())

    try page.run("html-insertion.js")

    #expect(
      page.messages == [
        "<b>p</b><s>b</s><span>m</span><u>f</u><i>a</i>",
        "<b>p</b><s>b</s><em>r</em><u>f</u><i>a</i>",
        "a<script>2</script><q>x</q>",
        "<a>e</a><a>g</a><b>p</b><s>b</s><em>r</em><u>f</u><i>a<script>2</script><q>x</q></i>"
          + #"<i onclick="y">c</i>"#,
        "<td>1</td>",
        "0 2",
        "null",
        "HierarchyRequestError HierarchyRequestError HierarchyRequestError "
          + "HierarchyRequestError TypeError",
      ])
  }

  @Test func withoutSanitizingOnlyTheUnsafeMethodsParse() throws {
    let page = DocumentPage("bindings.html")

    try page.run("set-html-unsafe.js")

    #expect(
      page.messages == [
        #"<script>1</script><i onclick="x">2</i> undefined undefined"#,
        "<p>1</p>",
        "TypeError",
      ])
  }

  @Test func withoutSanitizingThereIsNoSanitizerClass() throws {
    let page = DocumentPage("bindings.html")

    try page.run("typeof-sanitizer.js")

    #expect(page.messages == ["undefined"])
  }
}
