import Foundation
import Testing
import WebURL

@testable import WebSecurity

/// RFC 6797 section 8 through both stores.
@Suite struct HSTSStoreTests {
  enum Kind: CaseIterable {
    case inMemory
    case sqlite
  }

  /// A store of `kind` and what keeps it alive.
  struct Harness {
    let clock = ManualClock()
    let directory: TemporaryDirectory
    let store: any HSTSStore

    init(_ kind: Kind, preloadList: any HSTSPreloadList = EmptyHSTSPreloadList()) throws {
      directory = try TemporaryDirectory()
      switch kind {
      case .inMemory:
        store = InMemoryHSTSStore(clock: clock, preloadList: preloadList)
      case .sqlite:
        store = try SQLiteHSTSStore(
          url: directory.databaseURL, clock: clock, preloadList: preloadList)
      }
    }
  }

  static func url(_ text: String) -> WebURL { WebURL(text)! }

  @Test(arguments: Kind.allCases) func notesHostsOnlyOverSecureTransport(kind: Kind) async throws {
    let harness = try Harness(kind)
    let url = Self.url("https://a.example/")
    try await harness.store.receive(["max-age=60"], for: url, overSecureTransport: false)
    #expect(try await harness.store.entries().isEmpty)
    let entry = try await harness.store.receive(["max-age=60"], for: url, overSecureTransport: true)
    #expect(entry?.host == "a.example")
    #expect(try await harness.store.isKnownHSTSHost(url.host))
  }

  @Test(arguments: Kind.allCases) func onlyTheFirstFieldCountsAndIPAddressesAreNeverNoted(
    kind: Kind
  ) async throws {
    let harness = try Harness(kind)
    let host = Self.url("https://a.example/")
    try await harness.store.receive(
      ["max-age=x", "max-age=60"], for: host, overSecureTransport: true)
    #expect(try await !harness.store.isKnownHSTSHost(host.host))
    for address in ["https://127.0.0.1/", "https://[::1]/"] {
      try await harness.store.receive(
        ["max-age=60"], for: Self.url(address), overSecureTransport: true)
    }
    #expect(try await harness.store.entries().isEmpty)
  }

  @Test(arguments: Kind.allCases) func subdomainsNeedIncludeSubDomains(kind: Kind) async throws {
    let harness = try Harness(kind)
    let secure = { (text: String, field: String) in
      try await harness.store.receive([field], for: Self.url(text), overSecureTransport: true)
    }
    let known = { (text: String) in try await harness.store.isKnownHSTSHost(Self.url(text).host) }
    _ = try await secure("https://foo.example.com/", "max-age=60")
    #expect(try await !known("http://qaz.bar.foo.example.com/"))
    _ = try await secure("https://bar.foo.example.com/", "max-age=60; includeSubDomains")
    #expect(try await known("http://qaz.bar.foo.example.com/"))
    #expect(try await known("http://FOO.example.com./"))
    #expect(try await !known("http://example.com/"))
    #expect(try await !known("http://other.foo.example.com/"))
  }

  @Test(arguments: Kind.allCases) func entriesExpireAndMaxAgeZeroRemoves(kind: Kind) async throws {
    let harness = try Harness(kind)
    let url = Self.url("https://a.example/")
    try await harness.store.receive(["max-age=60"], for: url, overSecureTransport: true)
    harness.clock.advance(by: 59)
    #expect(try await harness.store.isKnownHSTSHost(url.host))
    harness.clock.advance(by: 1)
    #expect(try await !harness.store.isKnownHSTSHost(url.host))
    #expect(try await harness.store.entries().isEmpty)
    try await harness.store.receive(["max-age=60"], for: url, overSecureTransport: true)
    try await harness.store.receive(["max-age=0"], for: url, overSecureTransport: true)
    #expect(try await !harness.store.isKnownHSTSHost(url.host))
  }

  /// Section 8.3, under main fetch's conditions.
  @Test(arguments: Kind.allCases) func upgradesHTTPURLsAndMapsPort80(kind: Kind) async throws {
    let harness = try Harness(kind)
    try await harness.store.receive(
      ["max-age=60; includeSubDomains"],
      for: Self.url("https://a.example/"),
      overSecureTransport: true
    )
    let upgrade = { (text: String) in try await harness.store.upgraded(Self.url(text)).serialized }
    #expect(try await upgrade("http://a.example/x?y") == "https://a.example/x?y")
    #expect(try await upgrade("http://a.example:80/") == "https://a.example/")
    #expect(try await upgrade("http://b.a.example:8080/") == "https://b.a.example:8080/")
    #expect(try await upgrade("http://other.example/") == "http://other.example/")
    #expect(try await upgrade("ws://a.example/") == "ws://a.example/")
  }

  @Test func localhostIsNeverUpgraded() async throws {
    let store = InMemoryHSTSStore(
      preloadList: InMemoryHSTSPreloadList([
        HSTSPreloadEntry(host: "localhost", includeSubDomains: true)
      ])
    )
    #expect(try await store.upgraded(Self.url("http://a.localhost/")).scheme == "http")
  }

  @Test func thePreloadListCountsWithoutBeingStored() async throws {
    let preloadList = InMemoryHSTSPreloadList([
      HSTSPreloadEntry(host: "preloaded.example", includeSubDomains: true),
      HSTSPreloadEntry(host: "exact.example", includeSubDomains: false),
    ])
    let store = InMemoryHSTSStore(preloadList: preloadList)
    #expect(try await store.isKnownHSTSHost(Self.url("http://a.preloaded.example/").host))
    #expect(try await store.isKnownHSTSHost(Self.url("http://exact.example/").host))
    #expect(try await !store.isKnownHSTSHost(Self.url("http://a.exact.example/").host))
    #expect(await store.isPreloaded(Self.url("http://a.preloaded.example/").host))
    #expect(try await store.entries().isEmpty)
  }

  @Test func theSQLiteStoreKeepsHostsAcrossConnections() async throws {
    let directory = try TemporaryDirectory()
    let clock = ManualClock()
    do {
      let store = try SQLiteHSTSStore(url: directory.databaseURL, clock: clock)
      try await store.receive(
        ["max-age=60; includeSubDomains"], for: Self.url("https://a.example/"),
        overSecureTransport: true)
      #expect(try await store.schemaVersion == 1)
    }
    let reopened = try SQLiteHSTSStore(url: directory.databaseURL, clock: clock)
    let entries = try await reopened.entries()
    #expect(entries.map(\.host) == ["a.example"])
    #expect(entries.first?.includeSubDomains == true)
    #expect(entries.first?.expiry == clock.now().addingTimeInterval(60))
    try await reopened.removeAll()
    #expect(try await reopened.entries().isEmpty)
  }
}
