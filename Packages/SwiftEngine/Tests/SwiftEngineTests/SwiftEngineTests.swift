import EngineInterface
import Foundation
import SwiftEngine
import Testing

/// The engine used the way the app uses every engine: through `any Engine`
/// and `any Page` only.
@MainActor
@Suite struct SwiftEngineTests {
  private let engine: any Engine = SwiftEngine(transport: FixtureTransport())

  @Test func describesItself() {
    #expect(engine.identifier == "io.github.oncemoreintotheabyss.SwiftEngine")
    #expect(engine.name == "Swift")
    #expect(engine.symbolName == nil)
  }

  @Test func makesIndependentPages() async throws {
    let first = engine.makePage()
    let second = engine.makePage()
    first.load(try #require(URL(string: FixtureTransport.url("first.html").serialized)))
    try await wait { !first.isLoading }
    #expect(first.title == "The first page")
    #expect(second.currentURL == nil)
  }
}
