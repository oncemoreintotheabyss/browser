/// One request's stream on an HTTP/2 connection: the response head once it arrives, the body
/// received and not yet read, the flow-control windows, and whoever waits on it.
///
/// https://www.rfc-editor.org/rfc/rfc9113#section-5.1
struct HTTP2Stream {
  /// The response head, or the stream's failure, once known.
  var head: Result<Response, HTTP2StreamFailure>?
  var headWaiter: CheckedContinuation<Response, any Error>?
  /// Body pieces received and not yet read.
  var body: [[UInt8]] = []
  var bodyWaiter: CheckedContinuation<[UInt8]?, any Error>?
  /// The server ended the stream (END_STREAM).
  var isRemoteEnded = false
  /// This end has sent END_STREAM.
  var isLocalEnded = false
  var failure: HTTP2StreamFailure?
  /// How much body this end may still send.
  var sendWindow: Int
  /// How much more DATA the server may send on the stream before this end opens it.
  var receiveWindow: Int
  /// Body octets read since the last WINDOW_UPDATE for the stream.
  var unacknowledged = 0

  init(sendWindow: Int, receiveWindow: Int) {
    self.sendWindow = sendWindow
    self.receiveWindow = receiveWindow
  }

  /// Open or half-closed: counted against the server's SETTINGS_MAX_CONCURRENT_STREAMS.
  var isActive: Bool { failure == nil && !(isRemoteEnded && isLocalEnded) }
}

/// Why a stream failed, and whether the server is known not to have processed its request
/// (REFUSED_STREAM, or a GOAWAY that leaves it out), so it may be sent again on a new
/// connection (RFC 9113 section 8.7).
struct HTTP2StreamFailure: Error {
  var error: NetworkError
  var isRefused = false
}
