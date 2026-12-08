/// HTTP/1.1 and HTTP/2 under one `send`: an `https` request goes over the endpoint's HTTP/2
/// connection when the server speaks `h2`, and everything else through `HTTP1Client`. A request
/// the server refused (REFUSED_STREAM, or left out by GOAWAY), and an idempotent request whose
/// connection failed, is sent once more on a new connection (RFC 9113
/// section 8.7).
struct HTTPClient: Sendable {
  let http1: HTTP1Client
  let alpnConnector: any ALPNConnector
  let sessions: HTTP2Sessions

  func send(_ request: Request) async throws(NetworkError) -> Response {
    let endpoint = try HTTP1Endpoint(url: request.currentURL)
    guard endpoint.isSecure else { return try await http1.send(request) }
    var isRetry = false
    while true {
      guard
        let connection = try await sessions.connection(for: endpoint, connector: alpnConnector)
      else { return try await http1.send(request) }
      do throws(HTTP2StreamFailure) {
        return try await connection.send(request)
      } catch {
        let isConnectionLost = await !connection.isUsable
        if isConnectionLost { await sessions.forget(connection, for: endpoint) }
        let mayRetry =
          error.isRefused
          || (isConnectionLost && request.method.isIdempotent && error.error.kind != .cancelled)
        guard mayRetry, !isRetry, !Task.isCancelled else { throw error.error }
        isRetry = true
      }
    }
  }
}
