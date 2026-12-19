import Infra

/// One challenge of a `WWW-Authenticate` or `Proxy-Authenticate` header: an authentication
/// scheme, with either parameters or a `token68`.
///
/// https://www.rfc-editor.org/rfc/rfc9110#section-11.2
public struct AuthenticationChallenge: Sendable, Hashable {
  /// The scheme as the server wrote it; schemes compare case-insensitively (`isScheme(_:)`).
  public var scheme: String
  /// The parameters, by lowercased name, with quoted values unescaped.
  public var parameters: [String: String]
  public var token68: String?

  public init(scheme: String, parameters: [String: String] = [:], token68: String? = nil) {
    self.scheme = scheme
    self.parameters = parameters
    self.token68 = token68
  }

  /// The protection space the challenge names, if it does.
  public var realm: String? { parameters["realm"] }

  /// Whether the challenge's scheme is `name`, case-insensitively.
  public func isScheme(_ name: String) -> Bool {
    scheme.isASCIICaseInsensitiveMatch(name)
  }

  /// The challenges in a header's values, in order. A list element that is neither a
  /// challenge nor a parameter after one is skipped.
  public static func parse(_ values: [String]) -> [AuthenticationChallenge] {
    var challenges: [AuthenticationChallenge] = []
    for element in values.flatMap(HeaderValueSplitter.split) {
      var reader = ChallengeElementReader(element)
      if let parameter = reader.readParameter() {
        guard !challenges.isEmpty else { continue }
        challenges[challenges.count - 1].parameters[parameter.name] = parameter.value
      } else if let challenge = reader.readChallenge() {
        challenges.append(challenge)
      }
    }
    return challenges
  }
}
