import Fetch
import Synchronization

/// A fake origin server under Fetch that never touches the network: it answers each request
/// with what `respond` makes of it and its number (from 1), and keeps every request. A network
/// error from `respond` is thrown, as a failed connection is.
final class TestOrigin: HTTPNetwork {
  private let respond: @Sendable (Request, Int) -> Response
  private let sent = Mutex<[Request]>([])

  init(_ respond: @escaping @Sendable (Request, Int) -> Response) {
    self.respond = respond
  }

  var requests: [Request] { sent.withLock { $0 } }

  func send(_ request: Request) async throws -> Response {
    let number = sent.withLock { sent in
      sent.append(request)
      return sent.count
    }
    let response = respond(request, number)
    // A network error stands for the connection failing.
    if let error = response.networkError { throw error }
    return response
  }

  /// A 200 with `headers` and a body naming the request's number.
  static func ok(_ headers: [(String, String)], number: Int, streamed: Bool = false) -> Response {
    var headerList = HeaderList()
    for (name, value) in headers {
      headerList.append(name: name, value: value)
    }
    let body = Array("response \(number)".utf8)
    let stream = AsyncThrowingStream<[UInt8], any Error> { continuation in
      continuation.yield(body)
      continuation.finish()
    }
    return Response(headerList: headerList, body: streamed ? .stream(stream) : .bytes(body))
  }
}
