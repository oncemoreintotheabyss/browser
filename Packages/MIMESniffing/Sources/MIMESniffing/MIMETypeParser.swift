/// The steps of "parse a MIME type", over the code points of the input.
///
/// https://mimesniff.spec.whatwg.org/#parse-a-mime-type
struct MIMETypeParser {
  let input: [Unicode.Scalar]
  var position = 0

  /// A parser for a MIME type: step 1 removes leading and trailing HTTP whitespace.
  init(_ input: String) {
    self.input = Self.trimmingHTTPWhitespace(Array(input.unicodeScalars))
  }

  /// A parser over `input` as it is, for the header value algorithms that share its steps.
  init(untrimmed input: String) {
    self.input = Array(input.unicodeScalars)
  }

  var isPastEnd: Bool { position >= input.count }

  mutating func parse() -> MIMEType? {
    let type = collect { $0 != "/" }
    guard !type.isEmpty, type.allSatisfy(Self.isHTTPTokenCodePoint), !isPastEnd else {
      return nil
    }
    position += 1
    let subtype = Self.trimmingTrailingHTTPWhitespace(collect { $0 != ";" })
    guard !subtype.isEmpty, subtype.allSatisfy(Self.isHTTPTokenCodePoint) else { return nil }
    var mimeType = MIMEType(
      type: Self.asciiLowercased(Self.string(type)),
      subtype: Self.asciiLowercased(Self.string(subtype))
    )
    while !isPastEnd {
      guard let parameter = nextParameter() else { continue }
      let isNew = mimeType[parameter.name] == nil
      if !parameter.name.isEmpty,
        parameter.name.unicodeScalars.allSatisfy(Self.isHTTPTokenCodePoint),
        parameter.value.unicodeScalars.allSatisfy(Self.isHTTPQuotedStringTokenCodePoint), isNew
      {
        mimeType.parameters.append(parameter)
      }
    }
    return mimeType
  }

  /// Step 11's substeps 1 to 9, from the `;` before the parameter. `nil` where the standard
  /// continues or breaks without a value.
  private mutating func nextParameter() -> MIMEType.Parameter? {
    position += 1
    _ = collect(while: Self.isHTTPWhitespace)
    let name = Self.asciiLowercased(Self.string(collect { $0 != ";" && $0 != "=" }))
    if !isPastEnd {
      if input[position] == ";" { return nil }
      position += 1
    }
    guard !isPastEnd else { return nil }
    let value: [Unicode.Scalar]
    if input[position] == "\"" {
      value = collectHTTPQuotedString()
      _ = collect { $0 != ";" }
    } else {
      value = Self.trimmingTrailingHTTPWhitespace(collect { $0 != ";" })
      if value.isEmpty { return nil }
    }
    return MIMEType.Parameter(name: name, value: Self.string(value))
  }

  /// Fetch's "collect an HTTP quoted string" with extract-value true, from the opening `"`.
  ///
  /// https://fetch.spec.whatwg.org/#collect-an-http-quoted-string
  mutating func collectHTTPQuotedString() -> [Unicode.Scalar] {
    var value: [Unicode.Scalar] = []
    position += 1
    while true {
      value += collect { $0 != "\"" && $0 != "\\" }
      guard !isPastEnd else { break }
      let quoteOrBackslash = input[position]
      position += 1
      guard quoteOrBackslash == "\\" else { break }
      guard !isPastEnd else {
        value.append("\\")
        break
      }
      value.append(input[position])
      position += 1
    }
    return value
  }

  /// "Collect a sequence of code points" that satisfy `condition`.
  mutating func collect(while condition: (Unicode.Scalar) -> Bool) -> [Unicode.Scalar] {
    let start = position
    while !isPastEnd, condition(input[position]) {
      position += 1
    }
    return Array(input[start..<position])
  }

  static func string(_ scalars: some Sequence<Unicode.Scalar>) -> String {
    var text = String.UnicodeScalarView()
    text.append(contentsOf: scalars)
    return String(text)
  }

  static func asciiLowercased(_ text: String) -> String {
    string(
      text.unicodeScalars.map { scalar in
        ("A"..."Z").contains(scalar) ? Unicode.Scalar(UInt8(scalar.value) + 0x20) : scalar
      })
  }

  /// U+000A LF, U+000D CR, U+0009 TAB, or U+0020 SPACE.
  ///
  /// https://fetch.spec.whatwg.org/#http-whitespace
  static func isHTTPWhitespace(_ scalar: Unicode.Scalar) -> Bool {
    scalar == "\n" || scalar == "\r" || scalar == "\t" || scalar == " "
  }

  /// https://mimesniff.spec.whatwg.org/#http-token-code-point
  static func isHTTPTokenCodePoint(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar {
    case "!", "#", "$", "%", "&", "'", "*", "+", "-", ".", "^", "_", "`", "|", "~": true
    case "0"..."9", "A"..."Z", "a"..."z": true
    default: false
    }
  }

  /// https://mimesniff.spec.whatwg.org/#http-quoted-string-token-code-point
  static func isHTTPQuotedStringTokenCodePoint(_ scalar: Unicode.Scalar) -> Bool {
    scalar == "\t" || (0x20...0x7E).contains(scalar.value) || (0x80...0xFF).contains(scalar.value)
  }

  static func trimmingHTTPWhitespace(_ scalars: [Unicode.Scalar]) -> [Unicode.Scalar] {
    Array(trimmingTrailingHTTPWhitespace(scalars).drop(while: isHTTPWhitespace))
  }

  static func trimmingTrailingHTTPWhitespace(_ scalars: [Unicode.Scalar]) -> [Unicode.Scalar] {
    var trimmed = scalars
    while let last = trimmed.last, isHTTPWhitespace(last) {
      trimmed.removeLast()
    }
    return trimmed
  }
}
