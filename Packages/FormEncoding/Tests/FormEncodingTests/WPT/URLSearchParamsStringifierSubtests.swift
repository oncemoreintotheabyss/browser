import FormEncoding

/// `url/urlsearchparams-stringifier.any.js`, every subtest. The two that
/// take their object from a URL's `searchParams` go through `LinkedURL`.
enum URLSearchParamsStringifierSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-stringifier.any.js",
    upstreamTotal: 15,
    subtests: appended + parsed
  )

  /// Upstream's pattern: append `value` under `a`, then replace that pair
  /// with `name` holding `c`, and check each serialization.
  private static func serialize(
    _ subtest: String, value: (String, String), name: (String, String)
  ) -> WPTSubtest {
    WPTSubtest(subtest) {
      var params = URLSearchParams()
      params.append(name: "a", value: value.0)
      let first = params.serialized == "a=" + value.1
      params.delete(name: "a")
      params.append(name: name.0, value: "c")
      return first && params.serialized == name.1 + "=c"
    }
  }

  /// Appends each pair in turn, checking the serialization after each.
  private static func appending(_ subtest: String, _ steps: [(String, String)], _ results: [String])
    -> WPTSubtest
  {
    WPTSubtest(subtest) {
      var params = URLSearchParams()
      var serializations: [String] = []
      for (name, value) in steps {
        params.append(name: name, value: value)
        serializations.append(params.serialized)
      }
      return serializations == results
    }
  }

  private static let appended = [
    serialize("Serialize space", value: ("b c", "b+c"), name: ("a b", "a+b")),
    appending(
      "Serialize empty value",
      [("a", ""), ("a", ""), ("", "b"), ("", ""), ("", "")],
      ["a=", "a=&a=", "a=&a=&=b", "a=&a=&=b&=", "a=&a=&=b&=&="]
    ),
    appending("Serialize empty name", [("", "b"), ("", "b")], ["=b", "=b&=b"]),
    appending("Serialize empty name and value", [("", ""), ("", "")], ["=", "=&="]),
    serialize("Serialize +", value: ("b+c", "b%2Bc"), name: ("a+b", "a%2Bb")),
    appending("Serialize =", [("=", "a"), ("b", "=")], ["%3D=a", "%3D=a&b=%3D"]),
    appending("Serialize &", [("&", "a"), ("b", "&")], ["%26=a", "%26=a&b=%26"]),
    serialize("Serialize *-._", value: ("*-._", "*-._"), name: ("*-._", "*-._")),
    WPTSubtest("Serialize %") {
      serialize("", value: ("b%c", "b%25c"), name: ("a%b", "a%25b")).passes()
        && URLSearchParams("id=0&value=%").serialized == "id=0&value=%25"
    },
    serialize("Serialize \\0", value: ("b\u{0}c", "b%00c"), name: ("a\u{0}b", "a%00b")),
    serialize(
      "Serialize \u{1F4A9}",
      value: ("b\u{1F4A9}c", "b%F0%9F%92%A9c"),
      name: ("a\u{1F4A9}b", "a%F0%9F%92%A9b")
    ),
  ]

  private static let parsed = [
    WPTSubtest("URLSearchParams.toString") {
      URLSearchParams("a=b&c=d&&e&&").serialized == "a=b&c=d&e="
        && URLSearchParams("a = b &a=b&c=d%20").serialized == "a+=+b+&a=b&c=d+"
        && URLSearchParams("a=&a=b").serialized == "a=&a=b"
        && URLSearchParams("b=%2sf%2a").serialized == "b=%252sf*"
        && URLSearchParams("b=%2%2af%2a").serialized == "b=%252*f*"
        && URLSearchParams("b=%%2a").serialized == "b=%25*"
    },
    WPTSubtest("URLSearchParams connected to URL") {
      guard var url = LinkedURL("http://www.example.com/?a=b,c") else { return false }
      let parsed =
        url.url.attributes.href == "http://www.example.com/?a=b,c"
        && url.searchParams.serialized == "a=b%2Cc"
      url.updateSearchParams { $0.append(name: "x", value: "y") }
      return parsed
        && url.url.attributes.href == "http://www.example.com/?a=b%2Cc&x=y"
        && url.searchParams.serialized == "a=b%2Cc&x=y"
    },
    WPTSubtest("URLSearchParams must not do newline normalization") {
      guard var url = LinkedURL("http://www.example.com/") else { return false }
      url.updateSearchParams { params in
        params.append(name: "a\nb", value: "c\rd")
        params.append(name: "e\n\rf", value: "g\r\nh")
      }
      return url.searchParams.serialized == "a%0Ab=c%0Dd&e%0A%0Df=g%0D%0Ah"
    },
    WPTSubtest("Serialize U+0000 to U+00FF") {
      (0...0xFF).allSatisfy { codePoint in
        let character = String(Unicode.Scalar(UInt8(codePoint)))
        var params = URLSearchParams()
        params.append(name: character, value: character)
        let expected = expectedSerialization(of: character)
        return params.serialized == "\(expected)=\(expected)"
      }
    },
  ]

  /// Upstream's expectation: `+` for a space, the character itself for
  /// `*-._` and ASCII alphanumerics, and its UTF-8 bytes percent-encoded
  /// otherwise.
  private static func expectedSerialization(of character: String) -> String {
    let scalar = character.unicodeScalars.first ?? " "
    if scalar == " " { return "+" }
    if scalar.isASCII, scalar.properties.isAlphabetic || ("0"..."9").contains(scalar) {
      return character
    }
    if "*-._".unicodeScalars.contains(scalar) { return character }
    return character.utf8.map { byte in
      let digits = String(byte, radix: 16, uppercase: true)
      return "%" + (digits.count == 1 ? "0" + digits : digits)
    }.joined()
  }
}
