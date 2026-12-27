import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Keeps what it is told to report, as an engine's bindings would fire them.
@MainActor
private final class RecordingReporting: SecurityPolicyViolationReporting {
  var reported: [SecurityPolicyViolation] = []

  func report(_ violations: [SecurityPolicyViolation]) {
    reported += violations
  }
}

/// Selectors that never parse: these tests do not match anything.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

@MainActor
@Suite struct SecurityPolicyViolationReportingTests {
  private let violation = SecurityPolicyViolation(
    effectiveDirective: "script-src-elem", blockedURI: "inline",
    originalPolicy: "script-src 'none'", isReportOnly: false)

  @Test func aHostHasNoReportingUntilTheEngineGivesIt() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())

    #expect(host.violationReporting == nil)
  }

  @Test func thePageReportsThroughTheReportingTheEngineGave() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let reporting = RecordingReporting()
    host.violationReporting = reporting

    host.violationReporting?.report([violation])

    #expect(reporting.reported == [violation])
  }

  @Test func theHostDoesNotKeepTheReportingAlive() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    do {
      let reporting = RecordingReporting()
      host.violationReporting = reporting
    }

    #expect(host.violationReporting == nil)
  }
}
