import DocumentParser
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

  /// The page reports a parser script's violations while it parses, when the parser holds the
  /// tree and the host an empty one: nothing is read from the tree until the task runs.
  @Test func thePageMayReportWhileTheHostHoldsNoTree() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    var parsed = DocumentTree()
    swap(&page.host.tree, &parsed)

    page.host.violationReporting?.report(violations)
    swap(&page.host.tree, &parsed)
    try page.run("violation-reporting.js")
    timers.runAll()

    #expect(page.messages.count == 3)
  }
}
