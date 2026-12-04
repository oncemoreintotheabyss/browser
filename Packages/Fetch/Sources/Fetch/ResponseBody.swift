/// A response's body: all its bytes at once, or a stream of chunks as they arrive. The
/// standard's body is a `ReadableStream`; an `AsyncThrowingStream` is its counterpart here.
///
/// https://fetch.spec.whatwg.org/#concept-body
public enum ResponseBody: Sendable {
  case bytes([UInt8])
  case stream(AsyncThrowingStream<[UInt8], any Error>)

  /// "Fully read" the body: every byte, waiting for a stream to end. Throws what the stream
  /// throws.
  ///
  /// https://fetch.spec.whatwg.org/#body-fully-read
  public func allBytes() async throws -> [UInt8] {
    switch self {
    case .bytes(let bytes):
      return bytes
    case .stream(let stream):
      var bytes: [UInt8] = []
      for try await chunk in stream {
        bytes += chunk
      }
      return bytes
    }
  }
}

/// The classes of status the standard names.
///
/// https://fetch.spec.whatwg.org/#statuses
public enum Status {
  /// 101, 103, 204, 205, or 304: a response that has no body.
  ///
  /// https://fetch.spec.whatwg.org/#null-body-status
  public static func isNullBody(_ status: Int) -> Bool {
    [101, 103, 204, 205, 304].contains(status)
  }

  /// 200 to 299.
  ///
  /// https://fetch.spec.whatwg.org/#ok-status
  public static func isOK(_ status: Int) -> Bool { (200...299).contains(status) }

  /// 206 or 416.
  ///
  /// https://fetch.spec.whatwg.org/#range-status
  public static func isRange(_ status: Int) -> Bool { status == 206 || status == 416 }

  /// 301, 302, 303, 307, or 308.
  ///
  /// https://fetch.spec.whatwg.org/#redirect-status
  public static func isRedirect(_ status: Int) -> Bool {
    [301, 302, 303, 307, 308].contains(status)
  }
}
