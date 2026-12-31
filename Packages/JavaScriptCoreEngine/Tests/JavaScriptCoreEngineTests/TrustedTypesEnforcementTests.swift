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
        "TrustedHTMLParserOptions Range createContextualFragment true undefined",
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

  @Test func aScriptWhoseTextNoTrustedSinkGaveDoesNotRun() throws {
    let scripts = ManualScripts()
    let page = DocumentPage(
      "bindings.html", scripts: scripts, trustedTypes: RequiredTrustedTypes())

    try page.run("trusted-script-text.js")

    #expect(
      page.messages == [
        "HTMLScriptElement text|untrusted",
        "HTMLScriptElement text|node setter",
        "HTMLScriptElement text|trusted + more",
        "none",
      ])
    #expect(scripts.childTexts(in: page.host) == ["trusted", "split"])
    #expect(scripts.preparations.map(\.sourceText) == [nil, nil])
  }

  @Test func theDefaultPolicyGivesTheTextAScriptRuns() throws {
    let scripts = ManualScripts()
    let page = DocumentPage(
      "bindings.html", scripts: scripts, trustedTypes: RequiredTrustedTypes())

    try page.run("trusted-script-text-default-policy.js")

    #expect(page.messages == ["plain TrustedScript HTMLScriptElement text", "plain"])
    #expect(scripts.childTexts(in: page.host) == ["plain"])
    #expect(scripts.preparations.map(\.sourceText) == ["trusted plain"])
  }

  @Test func aReportOnlyPolicyLetsAnUntrustedScriptRun() throws {
    let scripts = ManualScripts()
    let page = DocumentPage(
      "bindings.html", scripts: scripts, trustedTypes: RequiredTrustedTypes(isReportOnly: true))

    try page.run("trusted-script-text-default-policy.js")

    #expect(scripts.preparations.map(\.sourceText) == ["trusted plain"])
  }

  @Test func theScriptsAFragmentParserLeavesToRunAreTrusted() throws {
    let scripts = ManualScripts()
    let page = DocumentPage(
      "bindings.html", scripts: scripts, trustedTypes: RequiredTrustedTypes())

    try page.run("trusted-script-text-fragment.js")

    #expect(page.messages == ["HTMLScriptElement text|1 + 2"])
    #expect(scripts.childTexts(in: page.host) == ["0"])
  }
}
