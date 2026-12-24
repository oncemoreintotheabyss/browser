import Foundation

@testable import Fetch

/// A port of web-platform-tests' `fetch/metadata/resources/echo-as-json.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78): the request's `Sec-Fetch-*` values as JSON,
/// allowing the request's `Origin` with credentials. A preflight without `Sec-Fetch-Mode: cors`
/// gets a 403; any other is allowed every method and header.
enum WPTEchoAsJSON {
  static func response(to request: Request) -> Response {
    var headerList: HeaderList = [
      ("Content-Type", "application/json"), ("Access-Control-Allow-Credentials", "true"),
    ]
    if let origin = request.headerList.get("Origin") {
      headerList.append(name: "Access-Control-Allow-Origin", value: origin)
    }
    guard request.method != Method("OPTIONS") else {
      guard request.headerList.get("Sec-Fetch-Mode") == "cors" else {
        return Response(status: 403, statusMessage: "Failed", body: .bytes([]))
      }
      headerList.append(name: "Access-Control-Allow-Methods", value: "*")
      headerList.append(name: "Access-Control-Allow-Headers", value: "*")
      return Response(status: 200, headerList: headerList, body: .bytes([]))
    }
    let value = { (name: String) in request.headerList.get(name) ?? "" }
    let echoed = [
      "dest": value("Sec-Fetch-Dest"), "mode": value("Sec-Fetch-Mode"),
      "site": value("Sec-Fetch-Site"), "user": value("Sec-Fetch-User"),
    ]
    let body = (try? JSONSerialization.data(withJSONObject: echoed)).map(Array.init) ?? []
    return Response(status: 200, headerList: headerList, body: .bytes(body))
  }
}
