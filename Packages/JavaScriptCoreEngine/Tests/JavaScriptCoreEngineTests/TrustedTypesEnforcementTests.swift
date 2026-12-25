import Testing

@MainActor
@Suite struct TrustedTypesEnforcementTests {
  @Test func sinksTakeTrustedTypesWhenThePageRequiresThem() throws {
    let page = DocumentPage("bindings.html", trustedTypes: RequiredTrustedTypes())

    try page.run("trusted-types-enforcement.js")

    #expect(
      page.messages == [
        "TypeError trusted-types trusted-types-policy other enforce",
        "TypeError  require-trusted-types-for trusted-types-sink Element innerHTML|<b>plain</b> enforce",
        "<i>trusted</i>",
        "TypeError TypeError",
        "TypeError false require-trusted-types-for trusted-types-sink Element onclick|go() enforce",
        "allowed fine",
        "go()",
        "TypeError go()",
        "TypeError go()",
        "TypeError TypeError TypeError",
        "b.js 2",
        "TypeError TypeError",
        "defaulted via TrustedHTML at Element innerHTML",
        "9",
      ])
  }

  @Test func aReportOnlyPolicyReportsWithoutBlocking() throws {
    let page = DocumentPage("bindings.html", trustedTypes: RequiredTrustedTypes(isReportOnly: true))

    try page.run("trusted-types-report-only.js")

    #expect(
      page.messages == [
        "<b>plain</b> report",
        "go() 1",
      ])
  }

  @Test func withoutEnforcementEverySinkTakesStrings() throws {
    let page = DocumentPage("bindings.html")

    try page.run("trusted-types-report-only.js")

    #expect(page.messages == ["<b>plain</b> none", "go() 0"])
  }
}
