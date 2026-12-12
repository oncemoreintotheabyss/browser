import Fetch
import Testing

@testable import HTTPCache

/// `Vary: Accept-Language` is matched after normalizing (RFC 9111 section 4.1): the order and
/// case of the languages do not matter, and a request whose first choice is the stored
/// response's `Content-Language` is given it.
@Suite struct AcceptLanguageVaryTests {
  typealias Setup = PrivateCacheTests.Setup

  static func origin(contentLanguage: String? = nil) -> Setup {
    var headers = [("Cache-Control", "max-age=100"), ("Vary", "Accept-Language")]
    if let contentLanguage { headers.append(("Content-Language", contentLanguage)) }
    return Setup { [headers] _, number in TestOrigin.ok(headers, number: number) }
  }

  static func accepting(_ languages: String) -> (inout Request) -> Void {
    { $0.headerList.set(name: "Accept-Language", value: languages) }
  }

  @Test(arguments: ["de, en", "eN, De", "en;q=1, de"])
  func theSameLanguagesMatch(languages: String) async throws {
    let setup = Self.origin()
    _ = try await setup.body(Self.accepting("en, de"))
    #expect(try await setup.body(Self.accepting(languages)) == "response 1")
  }

  @Test(arguments: ["en", "en, de;q=0.5", "en, fr"])
  func otherLanguagesDoNot(languages: String) async throws {
    let setup = Self.origin()
    _ = try await setup.body(Self.accepting("en, de"))
    #expect(try await setup.body(Self.accepting(languages)) == "response 2")
  }

  @Test(arguments: ["fr;q=0.5, de;q=1.0", "de, fr;q=0.9", "DE"])
  func aFirstChoiceOfTheContentLanguageMatches(languages: String) async throws {
    let setup = Self.origin(contentLanguage: "de")
    _ = try await setup.body(Self.accepting("en, de"))
    #expect(try await setup.body(Self.accepting(languages)) == "response 1")
  }

  /// A later choice, a first choice shared with another language (order does not rank them),
  /// or a language range that is not the content language exactly (the server may have a
  /// variant for `de-CH`).
  @Test(arguments: ["fr, de;q=0.5", "de, fr", "de-CH"])
  func otherChoicesDoNot(languages: String) async throws {
    let setup = Self.origin(contentLanguage: "de")
    _ = try await setup.body(Self.accepting("en, de"))
    #expect(try await setup.body(Self.accepting(languages)) == "response 2")
  }
}
