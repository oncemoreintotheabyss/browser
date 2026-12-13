import Fetch

/// web-platform-tests' `fetch/api/resources/cache.py` as a fake network under Fetch: a 304
/// with `X-HTTP-STATUS: 304` when the request's `If-None-Match` is its `ETag`, otherwise a
/// 200 with the `ETag`, `text/plain`, and its fixed content.
struct WPTConditionalGetServer: HTTPNetwork {
  static let etag = "\"123abc\""

  func send(_ request: Request) async throws -> Response {
    if request.headerList.get("If-None-Match") == Self.etag {
      return Response(
        status: 304, statusMessage: "Not Modified",
        headerList: [("X-HTTP-STATUS", "304")], body: .bytes([]))
    }
    let headerList: HeaderList = [("ETag", Self.etag), ("Content-Type", "text/plain")]
    return Response(
      status: 200, statusMessage: "OK", headerList: headerList,
      body: .bytes(Array("lorem ipsum dolor sit amet".utf8)))
  }
}
