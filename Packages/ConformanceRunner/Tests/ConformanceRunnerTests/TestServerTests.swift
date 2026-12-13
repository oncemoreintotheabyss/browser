import Foundation
import Testing

@testable import ConformanceRunner

/// A case that needs web-platform-tests' server skips without one, unless the server is meant
/// to be running, when it is an error.
struct TestServerTests {
  static func needsServerForC(_ testCase: TestCase<SampleCase>) -> Outcome {
    testCase.id == "c" ? .skip(.needsTestServer) : RatchetTests.uppercase(testCase)
  }

  @Test func skipsWhenNoServerIsRequired() async throws {
    let folders = Fixtures.packageFolders()
    let ratchet = Ratchet(row: SampleCase.row, folders: folders, environment: .init())
    let results = try await ratchet.run(SampleCase.adapter(folders), Self.needsServerForC)
    #expect(results.first { $0.id == "c" }?.outcome == .skip(.needsTestServer))
  }

  @Test func isAnErrorWhenTheServerIsRequired() async throws {
    let folders = Fixtures.packageFolders()
    let ratchet = Ratchet(
      row: SampleCase.row, folders: folders, environment: .init(requiresTestServer: true))
    try await withKnownIssue {
      try await ratchet.run(SampleCase.adapter(folders), Self.needsServerForC)
    } matching: { issue in
      issue.comments.contains { $0.rawValue.contains("needs a test server, and none is running") }
    }
    let record = try #require(try RatchetTests().records(in: folders.results).first)
    #expect(record.errors == 1)
    #expect(record.skipped == 0)
  }

  @Test func readsTheSwitchFromTheEnvironment() {
    let variables = ["CONFORMANCE_REQUIRE_TEST_SERVER": "1"]
    #expect(RatchetEnvironment(variables: variables).requiresTestServer)
    #expect(!RatchetEnvironment(variables: ["CI": "true"]).requiresTestServer)
  }
}
