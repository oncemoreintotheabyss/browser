import Testing

@MainActor
@Suite struct TrustedTypesTests {
  @Test func policiesMakeTrustedValuesAndTheFactoryNamesEachSinksType() throws {
    let page = DocumentPage("bindings.html")

    try page.run("trusted-types.js")

    #expect(
      page.messages == [
        "upper true true <B>12 \"<B>12\"",
        "true \"\" false",
        "TypeError",
        "TypeError",
        "null true []",
        "true",
        "TypeError",
        "TypeError",
        "TrustedScriptURL TrustedScript null TrustedScriptURL null",
        "TrustedHTML TrustedScript null null null",
        "alert(1)",
        "TypeError",
        "[object TrustedTypePolicyFactory] [object TrustedTypePolicy]",
      ])
  }

  @Test func missingArgumentsAndAnotherReceiverThrow() throws {
    let page = DocumentPage("bindings.html")

    try page.run("trusted-types-arguments.js")

    #expect(
      page.messages == [
        "TypeError TypeError TypeError",
        "TypeError TypeError TypeError",
        "TypeError TypeError TypeError",
        "TypeError TypeError",
        "TypeError [object TrustedTypePolicyFactory] get trustedTypes",
        "1",
      ])
  }
}
