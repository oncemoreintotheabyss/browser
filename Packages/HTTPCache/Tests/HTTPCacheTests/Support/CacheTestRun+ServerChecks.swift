import Fetch

/// `client/test.mjs`'s `checkServerRequests`: what the server saw, against what each request
/// expected it to see.
extension CacheTestRun {
  func checkServerRequests(_ responses: [Received], seen: [CacheTestSeenRequest])
    throws(CacheTestFailure)
  {
    var seenIndex = 0
    for (index, config) in test.requests.enumerated() {
      let number = index + 1
      let isSetup = config.isSetup("expected_type")
      let request = seen.indices.contains(seenIndex) ? seen[seenIndex] : nil
      var validators: [String] = []
      switch config["expected_type"]?.string {
      case "cached": continue
      case "not_cached":
        try CacheTestFailure.check(
          isSetup, request?.requestNumber == number,
          "Response \(number) comes from cache (\(request?.requestNumber.map(String.init) ?? "undefined") on server)"
        )
      case "etag_validated": validators = ["If-None-Match"]
      case "lm_validated": validators = ["If-Modified-Since"]
      default: break
      }
      seenIndex += 1
      for name in validators {
        try CacheTestFailure.check(
          isSetup, request != nil, "request \(number) wasn't sent to server")
        try CacheTestFailure.check(
          isSetup, request?.header(name) != nil,
          "request \(number) doesn't have \(name.lowercased()) header")
      }
      try checkRequestHeaders(request, config: config, number: number)
      try checkSavedHeaders(
        request, response: responses.indices.contains(index) ? responses[index] : nil,
        number: number)
      if let method = config["expected_method"]?.string {
        try CacheTestFailure.check(
          config.isSetup("expected_method"), request?.method == method,
          "Request \(number) had method \(request?.method ?? "undefined"), not \(method)")
      }
    }
  }

  private func checkRequestHeaders(
    _ request: CacheTestSeenRequest?, config: CacheTestRequest, number: Int
  ) throws(CacheTestFailure) {
    if config.has("expected_request_headers") {
      let isSetup = config.isSetup("expected_request_headers")
      try CacheTestFailure.check(isSetup, request != nil, "request \(number) wasn't sent to server")
      for header in config["expected_request_headers"]?.array ?? [] {
        if let name = header.string {
          try CacheTestFailure.check(
            isSetup, request?.header(name) != nil,
            "Request \(number) \(name) header not present.")
        } else if let parts = header.array, let name = parts.first?.string {
          let value = request?.header(name)
          let expected = parts.count > 1 ? parts[1].text : ""
          try CacheTestFailure.check(
            isSetup, value == expected,
            "Request \(number) header \(name) is \"\(value ?? "undefined")\", not \"\(expected)\"")
        }
      }
    }
    guard config.has("expected_request_headers_missing") else { return }
    let isSetup = config.isSetup("expected_request_headers_missing")
    try CacheTestFailure.check(isSetup, request != nil, "request \(number) wasn't sent to server")
    for header in config["expected_request_headers_missing"]?.array ?? [] {
      if let name = header.string {
        try CacheTestFailure.check(
          isSetup, request?.header(name) == nil,
          "Request \(number) \(name) header present.")
      } else if let parts = header.array, let name = parts.first?.string {
        let value = request?.header(name)
        try CacheTestFailure.check(
          isSetup, value != (parts.count > 1 ? parts[1].text : nil),
          "Request \(number) header \(name) is \"\(value ?? "")\"")
      }
    }
  }

  /// Every response header the server saved, as the client got it: but `Date`, and the
  /// cookie headers a browser hides (`defines.mjs`'s `skipResponseHeaders` and
  /// `forbiddenResponseHeaders`).
  private func checkSavedHeaders(_ request: CacheTestSeenRequest?, response: Received?, number: Int)
    throws(CacheTestFailure)
  {
    let skipped: Set<String> = ["date", "set-cookie", "set-cookie2"]
    for header in request?.savedHeaders ?? [] {
      let name = header[0].text
      guard !skipped.contains(name.lowercased()) else { continue }
      let value = (header[1].array ?? [header[1]]).map(\.text).joined(separator: ", ")
      let received = response?.headerList.get(name)
      try CacheTestFailure.check(
        true, received == value,
        "Response \(number) header \(name) is \"\(received ?? "null")\", not \"\(value)\"")
    }
  }
}
