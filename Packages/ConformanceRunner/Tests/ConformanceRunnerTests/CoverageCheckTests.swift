import Foundation
import Testing

@testable import ConformanceRunner

struct CoverageCheckTests {
  static let upstream = [
    CoverageFeature(id: "color", module: "css-color"),
    CoverageFeature(id: "hyphens", module: "css-text"),
    CoverageFeature(id: "letter-spacing", module: "css-text"),
    CoverageFeature(id: "text-align", module: "css-text"),
    CoverageFeature(id: "text-transform", module: "css-text"),
    CoverageFeature(id: "word-spacing", module: "css-text"),
    CoverageFeature(id: "zoom", module: "css-viewport"),
  ]

  func check(
    _ name: String, implemented: Set<String>, folders: PackageFolders = Fixtures.packageFolders(),
    mode: RatchetEnvironment.Mode = .check
  ) -> CoverageCheck {
    CoverageCheck(
      name: name, upstream: Self.upstream, implemented: implemented, folders: folders,
      environment: RatchetEnvironment(mode: mode))
  }

  @Test func everyFeatureImplementedOrListedWithAnIssueOrADecisionIsCovered() throws {
    let implemented: Set = ["color", "letter-spacing", "text-align", "word-spacing"]
    #expect(try check("css-properties", implemented: implemented).problems() == [])
  }

  @Test func aFeatureNeitherImplementedNorListedIsAProblem() throws {
    let check = check("css-properties", implemented: ["color", "text-align", "word-spacing"])
    let unlisted = CoverageProblem.unlisted(
      feature: "letter-spacing", list: "css-properties/css-text.txt")
    #expect(try check.problems() == [unlisted])
  }

  @Test func eachProblemOfAListIsFound() throws {
    let check = check("with-problems", implemented: ["color", "text-align"])
    let colors = "with-problems/css-color.txt"
    let text = "with-problems/css-text.txt"
    #expect(
      try check.problems() == [
        .notUpstream(feature: "rotate", list: colors),
        .misfiled(feature: "zoom", list: colors, module: "css-viewport"),
        .listedTwice(feature: "hyphens", list: text),
        .implemented(feature: "text-align", list: text),
        .withoutReference(feature: "text-transform", list: text),
        .missingDecision(feature: "word-spacing", list: text, decision: "decisions/not-on-file.md"),
        .unlisted(feature: "letter-spacing", list: text),
      ])
  }

  @Test func checkingRecordsAnIssueForEachProblem() throws {
    let check = check("css-properties", implemented: ["color", "text-align"])
    try withKnownIssue {
      try check.check()
    } matching: { issue in
      issue.comments.contains { $0.rawValue.hasPrefix("letter-spacing is not implemented") }
        || issue.comments.contains { $0.rawValue.hasPrefix("word-spacing is not implemented") }
    }
  }

  @Test func aProblemSaysWhatToDo() {
    let problem = CoverageProblem.unlisted(feature: "word-spacing", list: "css/css-text.txt")
    #expect(
      problem.description
        == "word-spacing is not implemented and not listed: add it to css/css-text.txt"
        + " with an issue (#123) or a support decision (decisions/<file>.md)")
  }

  @Test func recordingRewritesTheListsAndKeepsWhatTheySay() throws {
    let folders = try copyOfTheFixtureGaps()
    let check = check(
      "with-problems", implemented: ["color", "text-align"], folders: folders, mode: .record)
    let text = "with-problems/css-text.txt"
    #expect(
      try check.problems() == [
        .withoutReference(feature: "letter-spacing", list: text),
        .withoutReference(feature: "text-transform", list: text),
        .missingDecision(feature: "word-spacing", list: text, decision: "decisions/not-on-file.md"),
      ])
    let lists = folders.coverageGaps.appending(path: "with-problems")
    #expect(!FileManager.default.fileExists(atPath: lists.appending(path: "css-color.txt").path()))
    #expect(
      try contents(of: lists.appending(path: "css-text.txt"))
        == "hyphens #7\nletter-spacing\ntext-transform\nword-spacing decisions/not-on-file.md\n")
    #expect(try contents(of: lists.appending(path: "css-viewport.txt")) == "zoom #9\n")
  }

  @Test func tighteningOnlyDropsWhatNoLongerBelongs() throws {
    let folders = try copyOfTheFixtureGaps()
    let check = check(
      "with-problems", implemented: ["color", "text-align"], folders: folders, mode: .tighten)
    _ = try check.problems()
    let lists = folders.coverageGaps.appending(path: "with-problems")
    #expect(
      try contents(of: lists.appending(path: "css-text.txt"))
        == "hyphens #7\ntext-transform\nword-spacing decisions/not-on-file.md\n")
    #expect(try contents(of: lists.appending(path: "css-color.txt")) == "zoom #9\n")
  }

  /// The fixture gap lists, copied where a test may rewrite them.
  func copyOfTheFixtureGaps() throws -> PackageFolders {
    let copy = Fixtures.temporaryFolder()
    try FileManager.default.copyItem(at: Fixtures.folder.appending(path: "CoverageGaps"), to: copy)
    var folders = Fixtures.packageFolders()
    folders.coverageGaps = copy
    return folders
  }

  func contents(of file: URL) throws -> String {
    try String(contentsOf: file, encoding: .utf8)
  }
}
