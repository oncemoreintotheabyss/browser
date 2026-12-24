@testable import Fetch

/// A port of web-platform-tests' `fetch/content-encoding/gzip/resources/bad-gzip-body.py`,
/// `br/resources/bad-br-body.py`, and `zstd/resources/bad-zstd-body.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78): a
/// `Content-Encoding` the body is not actually in. The body streams, as one from the network
/// does, so it fails when it is read rather than when the response arrives.
enum WPTBadContentEncoding {
  static func response(coding: String) -> Response {
    let body = Array("not actually \(coding)".utf8)
    let stream = AsyncThrowingStream<[UInt8], any Error> { continuation in
      continuation.yield(body)
      continuation.finish()
    }
    return Response(
      status: 200, statusMessage: "OK", headerList: [("Content-Encoding", coding)],
      body: .stream(stream))
  }
}
