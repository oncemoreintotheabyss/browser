import Foundation
import Network

/// An HTTP server on this Mac, for what `URLSession` does only with a real response: follow a
/// redirect.
final class IconServer: Sendable {
  private let listener: NWListener
  private let queue = DispatchQueue(label: "IconServer")

  /// `answer` is a whole HTTP/1.1 response by the path asked for.
  init(answer: @escaping @Sendable (_ path: String) -> Data) throws {
    let parameters = NWParameters.tcp
    parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
    listener = try NWListener(using: parameters)
    listener.newConnectionHandler = { [queue] connection in
      connection.start(queue: queue)
      connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, _, _ in
        let line = String(decoding: data ?? Data(), as: UTF8.self).split(separator: " ")
        let path = line.count > 1 ? String(line[1]) : ""
        connection.send(
          content: answer(path), isComplete: true,
          completion: .contentProcessed { _ in connection.cancel() })
      }
    }
  }

  /// Starts it and returns the address it answers at.
  func start() async throws -> URL {
    let port = try await withCheckedThrowingContinuation {
      (continuation: CheckedContinuation<UInt16, any Error>) in
      listener.stateUpdateHandler = { [listener] state in
        switch state {
        case .ready:
          listener.stateUpdateHandler = nil
          continuation.resume(returning: listener.port?.rawValue ?? 0)
        case .failed(let error):
          listener.stateUpdateHandler = nil
          continuation.resume(throwing: error)
        default: break
        }
      }
      listener.start(queue: queue)
    }
    return URL(string: "http://127.0.0.1:\(port)/")!
  }

  func stop() { listener.cancel() }
}
