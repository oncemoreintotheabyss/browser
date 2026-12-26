import Testing

/// Web IDL's internal methods of legacy platform objects, for `NodeList` and
/// `HTMLCollection`.
///
/// https://webidl.spec.whatwg.org/#es-legacy-platform-objects
@MainActor
@Suite struct LegacyPlatformObjectTests {
  @Test func collectionsHaveIndexedAndNamedPropertiesThatScriptsCannotChange() throws {
    let page = DocumentPage("bindings.html")
    try page.run("legacy-collections.js")

    #expect(
      page.messages == [
        #"true true true 3 ["0","1","2"]"#,
        "false/true/true false/false/true undefined undefined",
        "TypeError TypeError TypeError kept kept undefined",
        "TypeError TypeError TypeError TypeError true",
      ])
  }
}
