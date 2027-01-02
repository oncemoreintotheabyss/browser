import Synchronization
import Testing
import WebURL

@testable import Fetch
@testable import WPTPageFetching

/// A test page's request goes out again only when its connection failed before the server
/// could answer it (#1886).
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

    func openWebSocket(_ request: Request) async throws -> Response {
      Response(status: 101)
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

  @Test func aFailedHandshakeIsSentAgain() async throws {
    let network = FailingNetwork([NetworkError(.secureConnectionFailed, "handshake")])
    let response = try await WPTResendingNetwork(network: network).send(Self.request)
    #expect(response.status == 200)
    #expect(network.sends.load(ordering: .relaxed) == 2)
  }

  @Test func aSafeRequestWhoseConnectionWasLostIsSentAgain() async throws {
    let network = FailingNetwork([
      NetworkError(.connectionLost, "the connection closed before the headers ended"),
      NetworkError(.timedOut, "Operation timed out"),
    ])
    let response = try await WPTResendingNetwork(network: network).send(Self.request)
    #expect(response.status == 200)
    #expect(network.sends.load(ordering: .relaxed) == 3)
  }

  @Test func anUnsafeRequestWhoseConnectionWasLostIsNotSentAgain() async throws {
    var request = Self.request
    request.method = Method("POST")
    let network = FailingNetwork([NetworkError(.connectionLost, "reset")])
    await #expect(throws: NetworkError.self) {
      try await WPTResendingNetwork(network: network).send(request)
    }
    #expect(network.sends.load(ordering: .relaxed) == 1)
  }

  @Test func aWebSocketConnectionIsTheNetworksBelow() async throws {
    let network = WPTResendingNetwork(network: FailingNetwork([]))
    let response = try await network.openWebSocket(Self.request)
    #expect(response.status == 101)
  }

  @Test func aResponseThatNeverCameIsNotSentAgain() async throws {
    let network = FailingNetwork([NetworkError(.timedOut, "no response within 10 seconds")])
    await #expect(throws: NetworkError.self) {
      try await WPTResendingNetwork(network: network).send(Self.request)
    }
    #expect(network.sends.load(ordering: .relaxed) == 1)
  }
}
