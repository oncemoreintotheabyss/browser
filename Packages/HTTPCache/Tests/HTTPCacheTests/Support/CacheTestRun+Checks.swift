import Fetch

/// `client/test.mjs`'s `checkResponse` and `checkResponseBody`, for request `number`.
extension CacheTestRun {
  func check(_ response: Received, config: CacheTestRequest, number: Int) throws(CacheTestFailure) {
    let serverCount = response.headerList.get("Server-Request-Count").flatMap { Int($0) }
    if let numbers = response.headerList.get("Request-Numbers")?.split(separator: " ") {
      try CacheTestFailure.check(true, Set(numbers).count == numbers.count, "retry")
    }
    try checkType(response, config: config, number: number, serverCount: serverCount)
    try checkStatus(response, config: config, number: number)
    try checkHeaders(response, config: config, number: number)
    if let interim = config["expected_interim_responses"]?.array, !interim.isEmpty {
      // Fetch skips interim responses and does not hand them on.
      try CacheTestFailure.check(
        config.isSetup("expected_interim_responses"), false, "Interim response 1 not received")
    }
    try checkBody(response, config: config)
  }

  private func checkType(
    _ response: Received, config: CacheTestRequest, number: Int, serverCount: Int?
  )
    throws(CacheTestFailure)
  {
    let isSetup = config.isSetup("expected_type")
    switch config["expected_type"]?.string {
    case "cached":
      if response.status == 304, serverCount == nil { return }
      try CacheTestFailure.check(
        isSetup, (serverCount ?? .max) < number, "Response \(number) does not come from cache")
    case "not_cached":
      try CacheTestFailure.check(
        isSetup, serverCount == number, "Response \(number) comes from cache")
    default:
      return
    }
  }

  private func checkStatus(_ response: Received, config: CacheTestRequest, number: Int)
    throws(CacheTestFailure)
  {
    let message = "Response \(number) status is \(response.status)"
    if let expected = config["expected_status"] {
      guard let code = expected.int else { return }
      try CacheTestFailure.check(
        config.isSetup("expected_status"), response.status == code, "\(message), not \(code)")
    } else if let given = config["response_status"]?.array?.first?.int {
      try CacheTestFailure.check(true, response.status == given, "\(message), not \(given)")
    } else if response.status == 999 {
      try CacheTestFailure.check(
        config.isSetup("expected_type"), false,
        "Request \(number) should have been conditional, but it was not.")
    } else {
      try CacheTestFailure.check(true, response.status == 200, "\(message), not 200")
    }
  }

  private func checkHeaders(_ response: Received, config: CacheTestRequest, number: Int)
    throws(CacheTestFailure)
  {
    let present = config.isSetup("expected_response_headers")
    for header in config["expected_response_headers"]?.array ?? [] {
      if let name = header.string {
        try CacheTestFailure.check(
          present, response.headerList.contains(name),
          "Response \(number) \(name) header not present.")
        continue
      }
      guard let parts = header.array, let name = parts.first?.string else { continue }
      let value = response.headerList.get(name)
      if parts.count > 2 {
        try CacheTestFailure.check(
          present, value != nil, "Response \(number) \(name) header not present.")
        try checkOperator(parts, value: value, response: response, isSetup: present, number: number)
        continue
      }
      let serverNow = response.headerList.get("Server-Now").flatMap { Int($0) }
      let expected = CacheTestDates.fixup(
        name: name, value: parts.count > 1 ? parts[1] : .null, serverNow: serverNow,
        baseURL: response.headerList.get("Server-Base-Url"), config: config)
      try CacheTestFailure.check(
        present, value == expected,
        "Response \(number) header \(name) is \"\(value ?? "null")\", not \"\(expected)\"")
    }
    let missing = config.isSetup("expected_response_headers_missing")
    // A `[name, value]` entry never fails upstream (it looks the header up the wrong way).
    for name in (config["expected_response_headers_missing"]?.array ?? []).compactMap(\.string) {
      try CacheTestFailure.check(
        missing, !response.headerList.contains(name),
        "Response \(number) includes unexpected header \(name)")
    }
  }

  /// `[name, '=', other]` and `[name, '>', number]`.
  private func checkOperator(
    _ parts: [JSONValue], value: String?, response: Received, isSetup: Bool, number: Int
  ) throws(CacheTestFailure) {
    let message = "Response \(number) header \(parts[0].text) is \(value ?? "null")"
    switch parts[1].string {
    case "=":
      let other = response.headerList.get(parts[2].text)
      try CacheTestFailure.check(
        isSetup, value == other, "\(message), should match \(parts[2].text)")
    case ">":
      let number = value.flatMap { Int($0.prefix { $0.isNumber }) }
      try CacheTestFailure.check(
        isSetup, (number ?? .min) > (parts[2].int ?? 0),
        "\(message), should be bigger than \(parts[2].text)")
    default:
      throw CacheTestFailure(isSetup: false, message: "Unknown expected-header operator")
    }
  }

  private func checkBody(_ response: Received, config: CacheTestRequest) throws(CacheTestFailure) {
    if config["check_body"]?.bool == false { return }
    let message = "Response body is \"\(response.body)\""
    if let expected = config["expected_response_text"] {
      guard let text = expected.string else { return }
      try CacheTestFailure.check(
        config.isSetup("expected_response_text"), response.body == text,
        "\(message), not \"\(text)\"")
    } else if let given = config["response_body"]?.string {
      try CacheTestFailure.check(true, response.body == given, "\(message), not \"\(given)\"")
    } else if ![204, 304].contains(response.status), config.method != "HEAD" {
      try CacheTestFailure.check(true, response.body == uuid, "\(message), not \"\(uuid)\"")
    }
  }
}
