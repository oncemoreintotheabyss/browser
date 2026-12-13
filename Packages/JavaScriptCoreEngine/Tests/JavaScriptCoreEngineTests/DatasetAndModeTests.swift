import Testing

@MainActor
@Suite struct DatasetAndModeTests {
  @Test func datasetReadsAndWritesDataAttributes() throws {
    let page = DocumentPage("bindings.html")
    try page.run("dataset.js")

    #expect(page.messages == ["red lime false", "x false backgroundColor,fooBar"])
  }

  @Test func compatModeComesFromTheDocumentsMode() throws {
    let standards = DocumentPage("bindings.html")
    try standards.run("compat-mode.js")
    let quirks = DocumentPage("quirks.html")
    try quirks.run("compat-mode.js")

    #expect(standards.messages == ["CSS1Compat"])
    #expect(quirks.messages == ["BackCompat"])
  }
}
