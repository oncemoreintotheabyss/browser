/// One directive of a policy: a lowercase name and its value, the tokens that followed the name.
///
/// https://w3c.github.io/webappsec-csp/#framework-directives
public struct CSPDirective: Sendable, Hashable {
  public let name: String
  public let value: [String]

  /// The value read as a source list: each token that is a source expression, in order. Tokens
  /// that are not are left out, as they match nothing.
  public let sourceList: [CSPSourceExpression]

  public init(name: String, value: [String]) {
    self.name = name
    self.value = value
    self.sourceList = value.compactMap(CSPSourceExpression.init(parsing:))
  }

  /// Whether the value holds the keyword, compared ASCII case-insensitively.
  public func contains(_ keyword: CSPKeyword) -> Bool {
    sourceList.contains(.keyword(keyword))
  }

  /// The name, then the value, separated by spaces.
  public var serialized: String {
    ([name] + value).joined(separator: " ")
  }
}
