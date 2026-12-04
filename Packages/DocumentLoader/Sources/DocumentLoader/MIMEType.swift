/// A MIME type record from the MIME Sniffing Standard: a type, a subtype, and parameters in the
/// order they came. Type, subtype, and parameter names are ASCII lowercase; values are kept as
/// written.
///
/// https://mimesniff.spec.whatwg.org/#mime-type-representation
public struct MIMEType: Sendable, Hashable {
  public struct Parameter: Sendable, Hashable {
    public var name: String
    public var value: String

    public init(name: String, value: String) {
      self.name = name
      self.value = value
    }
  }

  public var type: String
  public var subtype: String
  public var parameters: [Parameter]

  public init(type: String, subtype: String, parameters: [Parameter] = []) {
    self.type = type
    self.subtype = subtype
    self.parameters = parameters
  }

  /// `type/subtype`, without parameters.
  ///
  /// https://mimesniff.spec.whatwg.org/#mime-type-essence
  public var essence: String { "\(type)/\(subtype)" }

  /// Whether this is an HTML MIME type: its essence is `text/html`.
  ///
  /// https://mimesniff.spec.whatwg.org/#html-mime-type
  public var isHTML: Bool { essence == "text/html" }

  /// The value of the parameter named `name`, matched ASCII case-insensitively.
  public subscript(name: String) -> String? {
    let lowercasedName = MIMETypeParser.asciiLowercased(name)
    return parameters.first { $0.name == lowercasedName }?.value
  }

  /// "Serialize a MIME type": values that are not tokens are quoted, with `"` and `\` escaped.
  ///
  /// https://mimesniff.spec.whatwg.org/#serialize-a-mime-type
  public var serialized: String {
    var serialization = essence
    for parameter in parameters {
      serialization += ";\(parameter.name)="
      let value = parameter.value
      if value.isEmpty || !value.unicodeScalars.allSatisfy(MIMETypeParser.isHTTPTokenCodePoint) {
        var quoted = "\""
        for scalar in value.unicodeScalars {
          if scalar == "\"" || scalar == "\\" { quoted.unicodeScalars.append("\\") }
          quoted.unicodeScalars.append(scalar)
        }
        serialization += quoted + "\""
      } else {
        serialization += value
      }
    }
    return serialization
  }

  /// "Parse a MIME type": `nil` where the standard returns failure.
  ///
  /// https://mimesniff.spec.whatwg.org/#parse-a-mime-type
  public init?(parsing input: String) {
    var parser = MIMETypeParser(input)
    guard let mimeType = parser.parse() else { return nil }
    self = mimeType
  }
}
