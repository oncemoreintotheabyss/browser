import WebURL

/// The subtests of upstream's `url-setters-stripping.any.js` for one scheme
/// and one C0 control, written out from its loop. Upstream only tests U+0000,
/// U+0009, U+000A, U+000D, and U+001F; the searchParams subtests are left out
/// because this package has no `URLSearchParams`.
struct SettersStrippingCases {
  /// Where a subtest puts the code point in its value.
  enum Placement: String, CaseIterable {
    case leading
    case middle
    case trailing

    func place(_ part: String) -> String {
      switch self {
      case .leading: part + "test"
      case .middle: "te" + part + "st"
      case .trailing: "test" + part
      }
    }
  }

  static let codePoints: [UInt8] = [0x00, 0x09, 0x0A, 0x0D, 0x1F]
  static let schemes = ["https", "wpt++"]

  var scheme: String
  var codePoint: UInt8

  private var isSpecial: Bool { scheme == "https" }
  /// Tab and newlines are stripped from every setter's value.
  private var stripped: Bool { [0x09, 0x0A, 0x0D].contains(codePoint) }
  private var character: String { String(UnicodeScalar(codePoint)) }
  /// What JavaScript's `encodeURIComponent` makes of the code point.
  private var encoded: String { "%" + hexadecimal(width: 2) }
  private var reference: String { "U+" + hexadecimal(width: 4) }

  private func hexadecimal(width: Int) -> String {
    let digits = String(codePoint, radix: 16, uppercase: true)
    return String(repeating: "0", count: width - digits.count) + digits
  }

  var all: [SettersStrippingCase] {
    protocolCases + userinfoCases + hostCases + portCases + pathQueryAndFragmentCases
  }

  private func makeCase(
    _ description: String,
    attribute: WritableKeyPath<WebURL.Attributes, String>,
    input: String,
    expectedAttribute: String,
    expectedURL: SettersStrippingURL
  ) -> SettersStrippingCase {
    SettersStrippingCase(
      name: "Setting \(description) (\(scheme):)",
      scheme: scheme,
      attribute: attribute,
      input: input,
      expectedAttribute: expectedAttribute,
      expectedURL: expectedURL
    )
  }

  private var protocolCases: [SettersStrippingCase] {
    let target = isSpecial ? "http" : "wpt--"
    let expected = stripped ? target : scheme
    let expectedURL = SettersStrippingURL(scheme: expected)
    return [
      makeCase(
        "protocol with leading \(reference)",
        attribute: \.protocol,
        input: character + target,
        expectedAttribute: expected + ":",
        expectedURL: expectedURL
      ),
      makeCase(
        "protocol with \(reference) before inserted colon",
        attribute: \.protocol,
        input: target + character,
        expectedAttribute: expected + ":",
        expectedURL: expectedURL
      ),
    ]
  }

  private var userinfoCases: [SettersStrippingCase] {
    let properties: [(String, WritableKeyPath<WebURL.Attributes, String>)] = [
      ("username", \.username),
      ("password", \.password),
    ]
    return properties.flatMap { property, attribute in
      Placement.allCases.map { placement in
        let expected = placement.place(encoded)
        var expectedURL = SettersStrippingURL(scheme: scheme)
        if property == "username" {
          expectedURL.username = expected
        } else {
          expectedURL.password = expected
        }
        return makeCase(
          "\(property) with \(placement.rawValue) \(reference)",
          attribute: attribute,
          input: placement.place(character),
          expectedAttribute: expected,
          expectedURL: expectedURL
        )
      }
    }
  }

  private var hostCases: [SettersStrippingCase] {
    Placement.allCases.flatMap { placement in
      let expected = expectedHost(placement)
      var expectedURL = SettersStrippingURL(scheme: scheme)
      expectedURL.host = expected
      let input = placement.place(character)
      return [
        makeCase(
          "host with \(placement.rawValue) \(reference)",
          attribute: \.host,
          input: input,
          expectedAttribute: expected + ":8000",
          expectedURL: expectedURL
        ),
        makeCase(
          "hostname with \(placement.rawValue) \(reference)",
          attribute: \.hostname,
          input: input,
          expectedAttribute: expected,
          expectedURL: expectedURL
        ),
      ]
    }
  }

  /// U+0000, and U+001F in a special URL, are forbidden in a host, so the
  /// setter leaves the host as it was.
  private func expectedHost(_ placement: Placement) -> String {
    if codePoint == 0x00 || (isSpecial && codePoint == 0x1F) { return "host" }
    if stripped { return "test" }
    return placement.place(isSpecial ? character : encoded)
  }

  private var portCases: [SettersStrippingCase] {
    Placement.allCases.map { placement in
      let expected = expectedPort(placement)
      var expectedURL = SettersStrippingURL(scheme: scheme)
      expectedURL.port = expected
      return makeCase(
        "port with \(placement.rawValue) \(reference)",
        attribute: \.port,
        input: portInput(placement),
        expectedAttribute: expected,
        expectedURL: expectedURL
      )
    }
  }

  private func portInput(_ placement: Placement) -> String {
    switch placement {
    case .leading: character + "9000"
    case .middle: "90" + character + "00"
    case .trailing: "9000" + character
    }
  }

  /// The port setter stops at the first character that is not a digit.
  private func expectedPort(_ placement: Placement) -> String {
    switch placement {
    case .leading: stripped ? "9000" : "8000"
    case .middle: stripped ? "9000" : "90"
    case .trailing: "9000"
    }
  }

  private var pathQueryAndFragmentCases: [SettersStrippingCase] {
    let properties: [(String, WritableKeyPath<WebURL.Attributes, String>)] = [
      ("pathname", \.pathname),
      ("search", \.search),
      ("hash", \.hash),
    ]
    return properties.flatMap { property, attribute in
      Placement.allCases.map { placement in
        let expected = stripped ? "test" : placement.place(encoded)
        return makeCase(
          "\(property) with \(placement.rawValue) \(reference)",
          attribute: attribute,
          input: placement.place(character),
          expectedAttribute: separator(of: property) + expected,
          expectedURL: url(with: property, setTo: expected)
        )
      }
    }
  }

  private func separator(of property: String) -> String {
    switch property {
    case "pathname": "/"
    case "search": "?"
    default: "#"
    }
  }

  private func url(with property: String, setTo value: String) -> SettersStrippingURL {
    var url = SettersStrippingURL(scheme: scheme)
    switch property {
    case "pathname": url.pathname = value
    case "search": url.search = value
    default: url.hash = value
    }
    return url
  }
}
