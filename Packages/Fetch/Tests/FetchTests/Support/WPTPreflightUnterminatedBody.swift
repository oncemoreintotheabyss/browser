@testable import Fetch

/// A port of web-platform-tests' `fetch/api/resources/preflight-unterminated-body.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78): a CORS-preflight request is allowed by a response
/// whose body never ends; the request itself gets "actual request".
enum WPTPreflightUnterminatedBody {
  static func response(to request: Request) -> Response {
    let headerList: HeaderList = [
      ("Access-Control-Allow-Origin", request.headerList.get("Origin") ?? "*"),
      ("Access-Control-Allow-Methods", "GET"),
      ("Access-Control-Allow-Headers", "x-preflight-test"),
      ("Access-Control-Max-Age", "0"),
      ("Content-Type", "text/plain"),
    ]
    guard request.method == Method("OPTIONS") else {
      return Response(
        status: 200, headerList: headerList, body: .bytes(Array("actual request".utf8)))
    }
    let dots = [UInt8](repeating: UInt8(ascii: "."), count: 1024)
    let endless = AsyncThrowingStream<[UInt8], any Error>(unfolding: { dots })
    return Response(status: 200, headerList: headerList, body: .stream(endless))
  }
}
