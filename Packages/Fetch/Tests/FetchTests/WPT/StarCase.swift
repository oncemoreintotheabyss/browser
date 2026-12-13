/// One `preflightTest(...)` of web-platform-tests' `fetch/api/cors/cors-preflight-star.any.js`,
/// in its order.
struct StarCase {
  let succeeds: Bool
  let withCredentials: Bool
  let allowMethod: String
  let allowHeader: String
  let useMethod: String
  let useHeader: (String, String)?

  /// The subtest's name, as the script builds it.
  var name: String {
    let header = useHeader.map { "\($0.0),\($0.1)" } ?? ""
    return "CORS that \(succeeds ? "succeeds" : "fails") with credentials: \(withCredentials); "
      + "method: \(useMethod) (allowed: \(allowMethod)); header: \(header) (allowed: \(allowHeader))"
  }

  static let all: [StarCase] =
    [
      StarCase(true, false, "get", "x-test", "GET", ("X-Test", "1")),
      StarCase(true, false, "*", "x-test", "SUPER", ("X-Test", "1")),
      StarCase(true, false, "*", "*", "OK", ("X-Test", "1")),
      StarCase(false, true, "*", "*", "OK", ("X-Test", "1")),
      StarCase(false, true, "*", "", "PUT", nil),
      StarCase(false, true, "get", "*", "GET", ("X-Test", "1")),
      StarCase(false, true, "*", "*", "GET", ("X-Test", "1")),
      StarCase(true, true, "*", "*", "*", ("*", "1")),
    ] + safelistedCases + normalizedCases + patchCases + [
      StarCase(false, false, "*", "*", "POST", ("Authorization", "123")),
      StarCase(true, false, "*", "*, Authorization", "POST", ("Authorization", "123")),
    ]

  /// `GET`, `HEAD`, and `POST` pass whatever the case on either side.
  static let safelistedCases = ["GET", "HEAD", "POST"].flatMap { method in
    let lower = method.lowercased()
    return [
      StarCase(true, true, method, "*", method, nil), StarCase(true, true, method, "*", lower, nil),
      StarCase(true, true, lower, "*", method, nil), StarCase(true, true, lower, "*", lower, nil),
    ]
  }

  /// `DELETE` and `PUT` are normalized in the request but must be allowed in upper case.
  static let normalizedCases = ["DELETE", "PUT"].flatMap { method in
    let lower = method.lowercased()
    return [
      StarCase(true, true, method, "*", method, nil), StarCase(true, true, method, "*", lower, nil),
      StarCase(false, true, lower, "*", method, nil), StarCase(false, true, lower, "*", lower, nil),
    ]
  }

  /// `PATCH` is not normalized, so both sides must match exactly.
  static let patchCases = [
    StarCase(true, true, "PATCH", "*", "PATCH", nil),
    StarCase(false, true, "PATCH", "*", "patch", nil),
    StarCase(false, true, "patch", "*", "PATCH", nil),
    StarCase(true, true, "patch", "*", "patch", nil),
  ]

  init(
    _ succeeds: Bool,
    _ withCredentials: Bool,
    _ allowMethod: String,
    _ allowHeader: String,
    _ useMethod: String,
    _ useHeader: (String, String)?
  ) {
    self.succeeds = succeeds
    self.withCredentials = withCredentials
    self.allowMethod = allowMethod
    self.allowHeader = allowHeader
    self.useMethod = useMethod
    self.useHeader = useHeader
  }
}
