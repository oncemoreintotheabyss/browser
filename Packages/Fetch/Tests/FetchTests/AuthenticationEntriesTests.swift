import Testing
import WebURL

@testable import Fetch

/// An authentication entry covers its realm's protection space (RFC 9110 section 11.5): the
/// origin, and the paths at or under the directory of the URL that was challenged. A second
/// realm on the same origin does not get the first realm's credentials.
@Suite struct AuthenticationEntriesTests {
  static let alice = ServerCredential(user: "alice", password: "one")
  static let bob = ServerCredential(user: "bob", password: "two")

  static func basic(_ realm: String) -> AuthenticationChallenge {
    AuthenticationChallenge(scheme: "Basic", parameters: ["realm": realm])
  }

  static func url(_ string: String) throws -> WebURL {
    try #require(WebURL(string))
  }

  static func user(_ entries: AuthenticationEntries, at string: String) throws -> String? {
    entries.authorization(for: try url(string), method: "GET")?.credential.user
  }

  @Test func anEntryCoversItsDirectoryAndBelow() throws {
    let entries = AuthenticationEntries()
    _ = entries.store(
      Self.alice, answering: Self.basic("a"), for: try Self.url("http://site.test/a/page"))

    #expect(try Self.user(entries, at: "http://site.test/a/other") == "alice")
    #expect(try Self.user(entries, at: "http://site.test/a/deeper/page") == "alice")
    #expect(try Self.user(entries, at: "http://site.test/b/page") == nil)
    #expect(try Self.user(entries, at: "http://site.test:8080/a/page") == nil)
  }

  @Test func theDeepestEntryWins() throws {
    let entries = AuthenticationEntries()
    _ = entries.store(Self.alice, answering: Self.basic("a"), for: try Self.url("http://s.test/x"))
    _ = entries.store(
      Self.bob, answering: Self.basic("b"), for: try Self.url("http://s.test/b/page"))

    #expect(try Self.user(entries, at: "http://s.test/b/page") == "bob")
    #expect(try Self.user(entries, at: "http://s.test/a/page") == "alice")
  }

  @Test func aRealmsEntryWidensToBothDirectories() throws {
    let entries = AuthenticationEntries()
    _ = entries.store(
      Self.alice, answering: Self.basic("a"), for: try Self.url("http://s.test/a/one/page"))
    let isNew = entries.store(
      Self.alice, answering: Self.basic("a"), for: try Self.url("http://s.test/a/two/page"))

    #expect(!isNew)
    #expect(try Self.user(entries, at: "http://s.test/a/three/page") == "alice")
    #expect(try Self.user(entries, at: "http://s.test/b/page") == nil)
  }

  @Test func basicIsSentWithoutAChallengeToHash() throws {
    let entries = AuthenticationEntries()
    _ = entries.store(Self.alice, answering: nil, for: try Self.url("http://s.test/page"))

    let value = entries.authorization(for: try Self.url("http://s.test/page"), method: "GET")?
      .value
    #expect(value == Self.alice.basicAuthorization)
  }

  @Test func removeAllForgetsEveryEntry() throws {
    let entries = AuthenticationEntries()
    _ = entries.store(Self.alice, answering: nil, for: try Self.url("http://s.test/page"))
    entries.removeAll()

    #expect(try Self.user(entries, at: "http://s.test/page") == nil)
  }
}
