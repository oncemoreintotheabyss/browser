/// The cases of web-platform-tests' `cors/cors-safelisted-request-header.any.js` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78), in its order: a header, and whether it needs a
/// CORS-preflight.
enum WPTCORSSafelistCases {
  /// One `safelist(headers, expectPreflight)` call, with a single header.
  struct Case {
    let name: String
    let value: String
    let expectsPreflight: Bool

    /// The subtest's name, with the headers as `JSON.stringify` writes them.
    var title: String {
      let headers = "{\"" + name + "\":" + WPTCORSSafelistCases.jsonString(value) + "}"
      return (expectsPreflight ? "Preflight" : "No preflight") + " for " + headers
    }
  }

  static let all: [Case] =
    contentTypes.map { Case(name: "content-type", value: $0.0, expectsPreflight: $0.1) }
    + ranges.map { Case(name: "range", value: $0.0, expectsPreflight: $0.1) }

  static let contentTypes: [(String, Bool)] = [
    ("text /plain", true),
    ("text\t/\tplain", true),
    ("text/plain;", false),
    ("text/plain;garbage", false),
    ("text/plain;garbage\u{1}\u{2}", true),
    ("text/plain,", true),
    (",text/plain", true),
    ("text/plain,text/plain", true),
    ("text/plain,x/x", true),
    ("text/plain\u{B}", true),
    ("text/plain\u{C}", true),
    ("application/www-form-urlencoded", true),
    ("application/x-www-form-urlencoded;\u{7F}", true),
    ("multipart/form-data", false),
    ("multipart/form-data;\"", true),
  ]

  static let sixtyZeros = String(repeating: "0", count: 60)

  static let ranges: [(String, Bool)] = [
    ("100-200", true),
    ("MB=100-200", true),
    ("bytes=100-200", false),
    ("bytes =100-200", true),
    ("bytes\t=100-200", true),
    ("bytes=  100-200", true),
    ("bytes=\t\t100-200", true),
    ("bytes= \t100-200", true),
    ("bytes=100 -200", true),
    ("bytes=100\t-200", true),
    ("bytes=100- 200", true),
    ("bytes=100-\t200", true),
    ("bytes=100-200hello", true),
    ("bytes=abc-def", true),
    ("bytes=100-200,300-400", true),
    ("bytes=-200", true),
    ("bytes=200-", false),
    ("bytes=200-100", true),
    ("bytes=1" + sixtyZeros + "-2" + sixtyZeros, true),
    ("bytes 100-200", true),
    ("bytes = 100-200", true),
    (",bytes=100-200", true),
    ("bytes=,100-200", true),
    ("BYTES=100-200", true),
    ("Bytes=100-200", true),
    ("bytes=+0-100", true),
    ("bytes=0-+100", true),
    ("bytes=+5-", true),
    ("bytes=0--1", true),
    ("bytes\u{C}=100-200", true),
    ("bytes=\u{C}100-200", true),
    ("bytes=100\u{C}-200", true),
    ("bytes=100-\u{C}200", true),
    ("bytes=100-200\u{C}", true),
  ]

  /// A string as `JSON.stringify` writes it: quoted, with `"`, `\`, and control characters
  /// escaped.
  static func jsonString(_ value: String) -> String {
    var json = "\""
    for scalar in value.unicodeScalars {
      switch scalar {
      case "\"": json += "\\\""
      case "\\": json += "\\\\"
      case "\u{8}": json += "\\b"
      case "\t": json += "\\t"
      case "\n": json += "\\n"
      case "\u{C}": json += "\\f"
      case "\r": json += "\\r"
      default:
        guard scalar.value < 0x20 else {
          json.unicodeScalars.append(scalar)
          continue
        }

        let hex = String(scalar.value, radix: 16)
        json += "\\u" + String(repeating: "0", count: 4 - hex.count) + hex
      }
    }
    return json + "\""
  }
}
