import Infra

/// What an inline check reads from the element: the document layer builds one from its
/// element.
public struct CSPInlineElement: Sendable, Hashable {
  /// One attribute, as the element has it.
  public struct Attribute: Sendable, Hashable {
    public var name: String
    public var value: String

    public init(name: String, value: String) {
      self.name = name
      self.value = value
    }
  }

  /// Whether the element is a `<script>`.
  public var isScript: Bool
  /// The element's attributes, for "is element nonceable?". After nonce hiding the `nonce`
  /// attribute is still here, with an empty value.
  public var attributes: [Attribute]
  /// The element's cryptographic nonce (HTML's `[[CryptographicNonce]]` slot).
  public var nonce: String
  /// Whether the tokenizer reported a duplicate-attribute parse error for the element.
  public var hadDuplicateAttribute: Bool
  /// Whether the HTML parser inserted the element.
  public var isParserInserted: Bool

  public init(
    isScript: Bool,
    attributes: [Attribute] = [],
    nonce: String = "",
    hadDuplicateAttribute: Bool = false,
    isParserInserted: Bool = false
  ) {
    self.isScript = isScript
    self.attributes = attributes
    self.nonce = nonce
    self.hadDuplicateAttribute = hadDuplicateAttribute
    self.isParserInserted = isParserInserted
  }

  /// Is the element nonceable? Not when it has no `nonce` attribute, when a `<script>`'s
  /// attribute names or values hold `<link`, `<script`, or `<style` (a sign of dangling markup
  /// stealing the nonce), or when it had a duplicate attribute (section 6.7.3.1).
  ///
  /// https://w3c.github.io/webappsec-csp/#is-element-nonceable
  public var isNonceable: Bool {
    guard attributes.contains(where: { $0.name.asciiLowercased() == "nonce" }) else {
      return false
    }

    if isScript {
      let markers = ["<link", "<script", "<style"]
      let suspicious = attributes.contains { attribute in
        let name = attribute.name.asciiLowercased()
        let value = attribute.value.asciiLowercased()
        return markers.contains { name.contains($0) || value.contains($0) }
      }
      if suspicious { return false }
    }
    return !hadDuplicateAttribute
  }
}
