import Cookies
import Foundation
import Synchronization
import Testing

@testable import CookiesTestSupport

/// Every store reports the changes each of its calls makes, from HTTP or from script, as one
/// batch per call, to every stream it has handed out.
struct CookieStoreChangesTests {
  private let url = "https://www.example.com/"

  @Test(arguments: StoreKind.allCases)
  func reportsEachCallsChangesAsOneBatch(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    var changes = harness.store.changes().makeAsyncIterator()
    try await harness.set(url, "a=1")
    let script = StoreHarness.request(url, api: .nonHTTP)
    try harness.store.receiveSynchronously(setCookie: "b=2", for: script)
    try await harness.store.removeAll()

    let batches = [await changes.next(), await changes.next(), await changes.next()]
    #expect(batches.map { $0?.map(\.kind) } == [[.changed], [.changed], [.deleted, .deleted]])
    #expect(batches[0]?.first?.cookie.name == "a")
  }

  @Test(arguments: StoreKind.allCases)
  func aCallThatChangesNothingSendsNothing(kind: StoreKind) async throws {
    let harness = try StoreHarness(kind)
    var changes = harness.store.changes().makeAsyncIterator()
    _ = try await harness.cookies(url)
    try await harness.set(url, "a=1")
    #expect(await changes.next()?.map(\.cookie.name) == ["a"])
  }

  @Test(arguments: StoreKind.allCases)
  func anObserverIsToldBeforeTheCallReturnsUntilItsObservationEnds(kind: StoreKind) throws {
    let harness = try StoreHarness(kind)
    let script = StoreHarness.request(url, api: .nonHTTP)
    let names = Mutex<[String]>([])
    var observation: CookieChangeObservation? = harness.store.observeChanges { changes in
      names.withLock { $0 += changes.map(\.cookie.name) }
    }
    try harness.store.receiveSynchronously(setCookie: "a=1", for: script)
    #expect(names.withLock { $0 } == ["a"])
    #expect(observation != nil)

    observation = nil
    try harness.store.receiveSynchronously(setCookie: "b=2", for: script)
    #expect(names.withLock { $0 } == ["a"])
  }
}
