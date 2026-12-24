import Foundation
import Testing

@Suite struct ReftestTests {
  let root = ReferenceImage.fixtures.appending(path: "reftests")

  /// A reference outside the folders the package fetched is read as missing, however it got
  /// into the shared cache (#2934).
  @Test func findsTheReferencesOutsideTheFetchedFolders() throws {
    let test = try #require(try Reftest(file: root.appending(path: "fetched/page.html")))

    #expect(
      test.references(outside: ["fetched"], of: root).map(\.lastPathComponent) == [
        "other-ref.html"
      ])
    #expect(test.references(outside: ["fetched", "not-fetched"], of: root).isEmpty)
  }
}
