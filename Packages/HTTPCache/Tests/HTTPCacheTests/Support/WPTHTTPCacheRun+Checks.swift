import Fetch

/// `http-cache.js`'s `checkResponse`, `checkResponseBody`, and `checkRequests`.
extension WPTHTTPCacheRun {
  static let noBodyStatuses: Set<Int> = [204, 304]

  func checkResponse(_ response: Received, config: CacheTestRequest, number: Int)
    throws(CacheTestFailure)
  {
    let serverCount = response.headerList.get("Server-Request-Count").flatMap { Int($0) }
    switch config["expected_type"]?.string {
    case "error":
      throw CacheTestFailure(isSetup: false, message: "Request \(number) doesn't throw an error")
    case "cached":
      try CacheTestFailure.check(
        false, (serverCount ?? .max) < number, "Response \(number) does not come from cache")
    case "not_cached":
      try CacheTestFailure.check(
        false, serverCount == number, "Response \(number) comes from cache")
    default:
      break
    }
    let expected = expectedStatus(config)
    try CacheTestFailure.check(
      false, response.status == expected,
      "Response \(number) status is \(response.status), not \(expected)")
    // Upstream checks a sent header only when its third member is `true`: `header.len` is
    // undefined, so `header.len < 3` never holds.
    let sent = config.headers("response_headers").filter { $0.count > 2 && $0[2].bool == true }
    for header in sent + config.headers("expected_response_headers") {
      try checkHeader(header, in: response, number: number)
    }
  }

  /// `expected_status`, else `response_status` unless it is a 301 (which is followed), else
  /// 200.
  private func expectedStatus(_ config: CacheTestRequest) -> Int {
    if let status = config["expected_status"]?.int { return status }
    if let status = config["response_status"]?.array?.first?.int, status != 301 { return status }
    return 200
  }

  /// `assert_equals(response.headers.get(name), value)`: a string, or null for none.
  private func checkHeader(_ header: [JSONValue], in response: Received, number: Int)
    throws(CacheTestFailure)
  {
    guard let name = header.first?.string else { return }
    let value = header.count > 1 ? header[1] : .null
    let got = response.headerList.get(name)
    let matches = value == .null ? got == nil : (value.string != nil && got == value.string)
    try CacheTestFailure.check(
      false, matches,
      "Response \(number) header \(name) is \"\(got ?? "null")\", not \"\(value.text)\"")
  }

  func checkResponseBody(_ response: Received, config: CacheTestRequest) throws(CacheTestFailure) {
    let status = config["response_status"]?.array?.first?.int ?? 200
    let expected: String?
    if config.has("expected_response_text") {
      expected = config["expected_response_text"]?.string
    } else if config.has("response_body"), config["response_body"] != .null {
      expected = config["response_body"]?.text
    } else {
      expected = Self.noBodyStatuses.contains(status) ? nil : uuid
    }
    guard let expected else { return }
    try CacheTestFailure.check(
      false, response.body == expected,
      "Response body is \"\(response.body)\", not expected \"\(expected)\"")
  }

  /// What the server saw, request by request, skipping those expected from the cache: the
  /// validators and headers each was expected to carry, and with `check_count`, how many.
  func checkRequests(_ seen: [WPTHTTPCacheServer.Seen]) throws(CacheTestFailure) {
    var seenIndex = 0
    for (index, config) in requests.enumerated() {
      let number = index + 1
      let type = config["expected_type"]?.string
      if type == "cached" { continue }
      let validator = ["etag_validated": "if-none-match", "lm_validated": "if-modified-since"][
        type ?? ""]
      let isChecked = validator != nil || config.has("expected_request_headers")
      // Upstream reads the server's entry only to check it: a request that never reached
      // the server fails only then.
      guard seen.indices.contains(seenIndex) || !isChecked else {
        throw CacheTestFailure(
          isSetup: false, message: "TypeError: request \(number) did not reach the server")
      }
      let headerList = seen.indices.contains(seenIndex) ? seen[seenIndex].headerList : HeaderList()
      seenIndex += 1
      if let validator {
        try CacheTestFailure.check(
          false, headerList.contains(validator),
          "request \(number) doesn't have \(validator) header")
      }
      for header in config.headers("expected_request_headers") {
        guard let name = header.first?.string else { continue }
        let value = (header.count > 1 ? header[1] : .null).text
        let got = headerList.get(name)
        try CacheTestFailure.check(
          false, got == value,
          "request \(number) header \(name) value is \"\(got ?? "undefined")\", not \"\(value)\"")
      }
    }
    if test.checkCount == true {
      try CacheTestFailure.check(
        false, requests.count == seen.count,
        "assert_equals: expected \(requests.count) but got \(seen.count)")
    }
  }
}
