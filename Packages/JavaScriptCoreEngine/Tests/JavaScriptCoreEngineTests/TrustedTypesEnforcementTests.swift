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
        "TypeError TypeError TypeError TypeError",
        "b.js 2",
        "TypeError TypeError",
        "TypeError true",
        "TypeError",
        "defaulted via TrustedHTML at Element innerHTML",
        "12",
      ])
  }

  @Test func parserOptionsAPolicyMakesLetTheUnsafeParsingMethodsTakeStrings() throws {
    let scripts = ManualScripts()
    let page = DocumentPage(
      "bindings.html", scripts: scripts, trustedTypes: RequiredTrustedTypes(),
      sanitizing: RecordingSanitizing())

    try page.run("trusted-parser-options.js")

    #expect(
      page.messages == [
        "true 0",
        "<b>2</b><script>3</script>",
        "TypeError TypeError TypeError TypeError TypeError none",
        "TrustedHTMLParserOptions Element appendHTMLUnsafe true object",
        "<b>2</b><script>3</script><i>4</i>",
        "TrustedHTMLParserOptions Node afterHTMLUnsafe false undefined",
        "TypeError",
        "TrustedHTMLParserOptions Element innerHTML false undefined",
        "TrustedHTMLParserOptions Element insertAdjacentHTML false undefined",
        "TrustedHTMLParserOptions Element insertAdjacentHTML false undefined",
        "<i>8</i><b>7</b> <i>9</i>",
        "TrustedHTMLParserOptions Element outerHTML false undefined",
        "<u>10</u><b>7</b>",
        "TrustedHTMLParserOptions Element outerHTML false undefined",
        "NoModificationAllowedError",
        "TrustedHTMLParserOptions Range createContextualFragment false undefined",
        "1",
      ])
    #expect(scripts.preparations.count == 1)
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
