import Cookies
import Foundation
import Testing

@testable import CookiesTestSupport

/// A store read and written without suspending, as `document.cookie` needs: the same
/// algorithms, atomic against the store's other calls.
struct SynchronousCookieStoreTests {
  private let url = "https://www.example.com/a/b"

  @Test(arguments: StoreKind.allCases)
  func writesAndReadsACookieStringWithoutSuspending(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    let script = StoreHarness.request(url, api: .nonHTTP)
    let stored = try harness.store.receiveSynchronously(setCookie: "a=1; Path=/", for: script)
    #expect(stored?.name == "a")
    #expect(try harness.store.cookieStringSynchronously(for: script) == "a=1")
    #expect(try await harness.cookies(url) == "a=1")
  }

  @Test(arguments: StoreKind.allCases)
  func aScriptCannotReadOrReplaceAnHTTPOnlyCookie(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    try await harness.set(url, "h=1; Path=/; HttpOnly")
    let script = StoreHarness.request(url, api: .nonHTTP)
    #expect(try harness.store.receiveSynchronously(setCookie: "h=2; Path=/", for: script) == nil)
    #expect(try harness.store.cookieStringSynchronously(for: script) == "")
    #expect(try await harness.cookies(url) == "h=1")
  }

  @Test(arguments: StoreKind.allCases)
  func writesFromManyThreadsAtOnceAllLand(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    let store = harness.store
    let script = StoreHarness.request(url, api: .nonHTTP)
    try await withThrowingTaskGroup { group in
      for index in 0..<50 {
        group.addTask { try store.receiveSynchronously(setCookie: "s\(index)=1", for: script) }
        group.addTask { try await store.receive(setCookie: "h\(index)=1", for: script) }
      }
      try await group.waitForAll()
    }
    #expect(try await store.cookies().count == 100)
  }
}
