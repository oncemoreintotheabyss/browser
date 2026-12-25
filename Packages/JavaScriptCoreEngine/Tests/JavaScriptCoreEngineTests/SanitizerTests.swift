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

  @Test func withoutSanitizingThereIsNoSanitizerClass() throws {
    let page = DocumentPage("bindings.html")

    try page.run("typeof-sanitizer.js")

    #expect(page.messages == ["undefined"])
  }
}
