/// HTTP/1.1, HTTP/2, and HTTP/3 under one `send`: an `https` request goes over HTTP/3 when
/// the endpoint offered it and QUIC works (`http3`), else over the endpoint's HTTP/2
/// connection when the server speaks `h2`, and everything else through `HTTP1Client`. A request
/// the server refused (REFUSED_STREAM, or left out by GOAWAY), and an idempotent request whose
/// connection failed, is sent once more on a new connection (RFC 9113
/// section 8.7).
struct HTTPClient: Sendable {
  let http1: HTTP1Client
  let alpnConnector: any ALPNConnector
  let sessions: HTTP2Sessions
  /// HTTP/3, and where it was offered; nil for none.
  var http3: HTTP3Route?

  func send(_ request: Request) async throws(NetworkError) -> Response {
    let endpoint = try HTTP1Endpoint(url: request.currentURL)
    // A forced new connection goes over HTTP/1.1, which opens one; HTTP/2 and HTTP/3 share
    // theirs.
    guard endpoint.isSecure, !request.forcesNewConnection else {
      return try await http1.send(request)
    }
    if let http3, let response = try await http3.send(request, to: endpoint) { return response }
    let response = try await sendOverTCP(request, to: endpoint)
    http3?.altServices.record(response.headerList.get("Alt-Svc"), for: endpoint)
    return response
  }

  /// HTTP/2 when the server speaks it, else HTTP/1.1.
  private func sendOverTCP(_ request: Request, to endpoint: HTTP1Endpoint)
    async throws(NetworkError)
    -> Response
  {
    var isRetry = false
    while true {
      guard
        let connection = try await sessions.connection(
          for: endpoint, connector: alpnConnector, pool: http1.pool)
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
