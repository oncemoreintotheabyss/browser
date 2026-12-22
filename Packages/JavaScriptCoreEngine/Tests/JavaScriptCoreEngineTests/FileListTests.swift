import Testing

@MainActor
@Suite struct FileListTests {
  @Test func fileListIsAnInterfaceNoScriptCanConstruct() throws {
    let page = DocumentPage("bindings.html")
    try page.run("file-list.js")

    #expect(page.messages == ["function TypeError 1 function true TypeError [object FileList]"])
  }
}
