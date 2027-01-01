import Testing
import Typesetting

@testable import SwiftEngine

/// A document is prepared again only when something lands that changes it, however late the
/// tasks that wait for its stylesheets and images get to run.
@Suite struct PagePreparationStagesTests {
  /// Often enough that the tasks finish in every order.
  private static let attempts = 200

  @Test(arguments: [Duration.zero, .seconds(60)])
  func aDocumentWithNothingToLoadIsWholeAtOnce(timeLimit: Duration) async throws {
    #expect(try await laterStages(of: "second.html", timeLimit: timeLimit) == 0)
  }

  @Test func aDocumentIsWholeOnceItsStylesheetsAreIn() async throws {
    #expect(try await laterStages(of: "linked.html", timeLimit: .seconds(60)) == 0)
  }

  /// How many stages of the fixture page `name` after its first are given, over all attempts.
  private func laterStages(of name: String, timeLimit: Duration) async throws -> Int {
    let document = try await FixtureTransport.document(name)
    let preparation = PagePreparation(
      textMeasurer: FixedWidthTextMeasurer(),
      subresources: TransportSubresourceFetcher(transport: FixtureTransport()),
      timeLimit: timeLimit)
    var count = 0
    for _ in 0..<Self.attempts {
      let kept = await preparation.start(document)
      guard let rest = await preparation.prepare(document, from: kept).rest else { continue }
      for await _ in rest.updates {
        count += 1
      }
    }
    return count
  }
}
