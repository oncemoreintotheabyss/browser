import Foundation
import Testing

@Suite struct TestCaseCallTests {
  private func script(_ path: String) throws -> String {
    let text = try String(contentsOf: Suite.url("wpt/\(path)"), encoding: .utf8)
    return try #require(GeneratedPageMarkup(markup: text).inlineScripts.first)
  }

  @Test func readsEachScenarioAsItsStringMembers() throws {
    let call = try #require(
      try TestCaseCall(script: script("mixed-content/gen/top.meta/opt-in/fetch.https.html")))

    #expect(call.scenarios.count == 5)
    #expect(call.scenarios.first?["expectation"] == "allowed")
    #expect(call.scenarios.first?["origin"] == "same-https")
    #expect(call.scenarios.first?["source_context_list"] == nil)
  }

  @Test func readsEachScenariosSourceContexts() throws {
    let call = try #require(
      try TestCaseCall(
        script: script("mixed-content/gen/worker-classic.http-rp/opt-in/fetch.https.html")))

    #expect(call.sourceContextLists.count == call.scenarios.count)
    let context = try #require(call.sourceContextLists.first?.first)
    #expect(context.type == "worker-classic")
    #expect(context.policyDeliveries.first?["deliveryType"] == "http-rp")
    #expect(context.policyDeliveries.first?["key"] == "mixedContent")
    #expect(context.policyDeliveries.first?["value"] == "opt-in")
  }

  @Test func isNilForAScriptWithoutTheCall() throws {
    #expect(try TestCaseCall(script: "start();") == nil)
  }
}
