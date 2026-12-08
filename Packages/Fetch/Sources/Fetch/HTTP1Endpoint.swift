import WebURL

/// Where a connection goes: the scheme (TCP for `http`, TLS for `https`), the host, the port,
/// and the network partition key. Connections are reused only for the same endpoint.
struct HTTP1Endpoint: Hashable, Sendable {
  var isSecure: Bool
  var host: WebURL.Host
  var port: UInt16
  var partitionKey: NetworkPartitionKey?

  /// The endpoint of an HTTP(S) URL with a host.
  init(url: WebURL) throws(NetworkError) {
    guard url.scheme == "http" || url.scheme == "https", let host = url.host else {
      throw NetworkError(.blocked, "\(url.serialized) is not an HTTP(S) URL with a host")
    }
    isSecure = url.scheme == "https"
    self.host = host
    port = url.port ?? (isSecure ? 443 : 80)
  }

  /// The endpoint of the request's current URL, in its network partition.
  init(request: Request) throws(NetworkError) {
    try self.init(url: request.currentURL)
    partitionKey = NetworkPartitionKey(request)
  }
}
