import Testing

@testable import ConformanceRunner

struct CoverageGapTests {
  @Test func aLineNamesTheFeatureAndItsIssue() {
    let gap = CoverageGap(line: "text-transform #3432")
    #expect(gap.feature == "text-transform")
    #expect(gap.reference == .issue(3432))
  }

  @Test func aLineCanNameASupportDecisionInstead() {
    let gap = CoverageGap(line: "zoom decisions/not-supporting-zoom.md")
    #expect(gap.feature == "zoom")
    #expect(gap.reference == .decision("decisions/not-supporting-zoom.md"))
  }

  @Test func aFeatureMayHaveSpacesInIt() {
    let gap = CoverageGap(line: "a href #12")
    #expect(gap.feature == "a href")
    #expect(gap.reference == .issue(12))
  }

  @Test func aLineWithoutAnIssueOrADecisionHasNoReference() {
    #expect(CoverageGap(line: "text-transform").reference == nil)
    #expect(CoverageGap(line: "text-transform").feature == "text-transform")
    #expect(CoverageGap(line: "text-transform #").reference == nil)
    #expect(CoverageGap(line: "text-transform #3432").reference != nil)
    #expect(CoverageGap(line: "text-transform notes.md").feature == "text-transform notes.md")
  }

  @Test func writesTheLineItWasReadFrom() {
    for line in ["text-transform #3432", "zoom decisions/not-supporting-zoom.md", "hyphens"] {
      #expect(CoverageGap(line: line).line == line)
    }
  }
}
