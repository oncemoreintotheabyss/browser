import Testing

@testable import Fetch

/// web-platform-tests' generated referrer-policy files whose scenarios run in the top-level
/// document (`ReferrerPolicyGeneratedFile.folders`), at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78, one ratchet per file: each scenario read from the
/// file's `TestCase([...])` call and run at the request level (`ReferrerPolicyScenarioRun`).
@Suite struct WPTReferrerPolicyGeneratedTests {
  static let paths = ReferrerPolicyGeneratedFile.paths()

  @Test func theFilesAreThere() {
    #expect(Self.paths.count == 667, "Suites/wpt is missing referrer-policy: run script/bootstrap")
  }

  @Test(arguments: paths)
  func file(path: String) async throws {
    let file = try ReferrerPolicyGeneratedFile(path: path)
    var outcomes: [(name: String, passed: Bool)] = []
    for scenario in file.scenarios {
      let run = ReferrerPolicyScenarioRun(file: file, scenario: scenario)
      guard run.isRun else { continue }
      outcomes.append((scenario.description, await run.passes()))
    }
    try Ratchet(upstreamPath: "wpt/\(path)", upstreamTotal: file.scenarios.count)
      .check(outcomes)
  }
}
