import Testing
import WPTPageFetching

@testable import Fetch
@testable import FetchTestSupport

/// web-platform-tests' generated referrer-policy files whose scenarios run in the top-level
/// document (`ReferrerPolicyGeneratedFile.folders`), at commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78, one ratchet per file: each scenario read from the
/// file's `TestCase([...])` call and run at the request level (`ReferrerPolicyScenarioRun`)
/// against wptserve, a few files at a time (`WPTPageSlots`).
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTReferrerPolicyGeneratedTests {
  static let paths = ReferrerPolicyGeneratedFile.paths()

  /// One network for every file: a connection for each of its few thousand scenarios would
  /// fill wptserve's queue of connections and stall it.
  private static let network = Result { try WPTServer.current?.network() }

  @Test func theFilesAreThere() {
    #expect(Self.paths.count == 667, "Suites/wpt is missing referrer-policy: run script/bootstrap")
  }

  @Test(arguments: paths)
  func file(path: String) async throws {
    let file = try ReferrerPolicyGeneratedFile(path: path)
    let server = try #require(WPTServer.current)
    let network = try #require(try Self.network.get())
    await WPTPageSlots.shared.take()
    let outcomes: [(name: String, passed: Bool)]
    do {
      outcomes = try await Self.outcomes(file, server: server, network: network)
    } catch {
      await WPTPageSlots.shared.give()
      throw error
    }
    await WPTPageSlots.shared.give()
    try Ratchet(upstreamPath: "wpt/\(path)", upstreamTotal: file.scenarios.count)
      .check(outcomes)
  }

  private static func outcomes(
    _ file: ReferrerPolicyGeneratedFile, server: WPTServer, network: any HTTPNetwork
  ) async throws -> [(name: String, passed: Bool)] {
    var outcomes: [(name: String, passed: Bool)] = []
    for scenario in file.scenarios {
      let run = try ReferrerPolicyScenarioRun(
        file: file, scenario: scenario, server: server, network: network)
      guard run.isRun else { continue }
      outcomes.append((scenario.description, try await run.passes()))
    }
    return outcomes
  }
}
