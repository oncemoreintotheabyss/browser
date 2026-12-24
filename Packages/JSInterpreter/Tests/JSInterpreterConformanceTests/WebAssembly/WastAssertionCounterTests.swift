import Foundation
import Testing

@Suite struct WastAssertionCounterTests {
  static let fixtures = Test262.packageRoot.appending(path: "Tests/Fixtures/wast")

  @Test func countsTopLevelAssertionsOutsideCommentsAndStrings() throws {
    let source = try Data(contentsOf: Self.fixtures.appending(path: "assertions.wast"))

    #expect(WastAssertionCounter.count(in: Array(source)) == 3)
  }
}
