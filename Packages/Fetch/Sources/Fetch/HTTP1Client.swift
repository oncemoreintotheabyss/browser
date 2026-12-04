/// HTTP/1.1 over connections a connector opens (RFC 9112): writes the request, then reads
/// the response with `HTTP1ResponseParser`. A response that is not HTTP is a
/// `badServerResponse`, and one cut short a `connectionLost`.
///
/// https://www.rfc-editor.org/rfc/rfc9112
struct HTTP1Client: Sendable {
  let connector: any HTTP1Connector

  func send(_ request: Request) async throws(NetworkError) -> Response {
    let endpoint = try HTTP1Endpoint(url: request.currentURL)
    let transport = try await connector.connect(to: endpoint)
    defer { transport.close() }
    try await transport.send(HTTP1Request.bytes(for: request))
    var parser = HTTP1ResponseParser(isHeadRequest: request.method == .head)
    var isEndOfStream = false
    while true {
      do throws(HTTP1Failure) {
        if let response = try parser.response(isEndOfStream: isEndOfStream) { return response }
      } catch {
        throw error.networkError
      }
      if isEndOfStream { throw NetworkError(.connectionLost, "the connection closed early") }
      if let bytes = try await transport.receive() {
        parser.append(bytes)
      } else {
        isEndOfStream = true
      }
    }
  }
}
