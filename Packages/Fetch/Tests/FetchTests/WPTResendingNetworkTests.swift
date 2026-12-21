import Synchronization
import Testing
import WebURL

@testable import Fetch
@testable import WPTPageFetching

/// A test page's request goes out again only when its connection was never made (#1886).
@Suite struct WPTResendingNetworkTests {
  /// Fails with each of `failures` in turn, then answers 200.
  final class FailingNetwork: HTTPNetwork {
    let failures: Mutex<[NetworkError]>
    let sends = Atomic(0)

    init(_ failures: [NetworkError]) {
      self.failures = Mutex(failures)
    }

    func send(_ request: Request) async throws -> Response {
      sends.add(1, ordering: .relaxed)
      if let failure = failures.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) {
        throw failure
      }
      return Response(status: 200)
    }
  }

  static let request = Request(url: WebURL("http://web-platform.test:8000/")!)
  static let noConnection = NetworkError(.timedOut, "no connection within 10 seconds")

  @Test func aConnectionNeverMadeIsSentAgain() async throws {
    let network = FailingNetwork([Self.noConnection, NetworkError(.cannotConnect, "refused")])
    let response = try await WPTResendingNetwork(network: network).send(Self.request)
    #expect(response.status == 200)
    #expect(network.sends.load(ordering: .relaxed) == 3)
  }

  @Test func aConnectionNeverMadeFailsAfterTheResends() async throws {
    let network = FailingNetwork(Array(repeating: Self.noConnection, count: 3))
    await #expect(throws: NetworkError.self) {
      try await WPTResendingNetwork(network: network).send(Self.request)
    }
    #expect(network.sends.load(ordering: .relaxed) == 3)
  }

  @Test func aResponseThatNeverCameIsNotSentAgain() async throws {
    let network = FailingNetwork([NetworkError(.timedOut, "no response within 10 seconds")])
    await #expect(throws: NetworkError.self) {
      try await WPTResendingNetwork(network: network).send(Self.request)
    }
    #expect(network.sends.load(ordering: .relaxed) == 1)
  }
}
