import ScriptEngineInterface
import Testing

@MainActor
@Suite struct ViolationReportingTests {
  private let violations = [
    SecurityPolicyViolation(
      effectiveDirective: "script-src-elem", blockedURI: "inline", sample: "alert(1)",
      originalPolicy: "script-src 'none'", isReportOnly: false),
    SecurityPolicyViolation(
      effectiveDirective: "script-src-elem", blockedURI: "http://a.test/x.js",
      originalPolicy: "script-src 'self'", isReportOnly: true),
  ]

  @Test func theBindingsFireWhatThePageReportsAtTheDocumentInATask() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("violation-reporting.js")

    page.host.violationReporting?.report(violations)
    #expect(page.messages == ["listening"])
    timers.runAll()

    #expect(
      page.messages == [
        "listening",
        "true script-src-elem script-src-elem inline alert(1) script-src 'none' enforce",
        "true script-src-elem script-src-elem http://a.test/x.js  script-src 'self' report",
      ]
    )
  }
}
