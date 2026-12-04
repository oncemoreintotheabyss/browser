/// An attribute of an element the tree builder creates, after the adjustments tree
/// construction makes in foreign content: `xlink:href` on an SVG element arrives with the
/// XLink namespace, the prefix `xlink`, and the local name `href`, and `viewbox` arrives as
/// `viewBox`. On an HTML element the namespace and prefix are `nil`.
public struct HTMLTreeAttribute: Equatable, Sendable {
  public var namespace: HTMLAttributeNamespace?
  public var prefix: String?
  public var localName: String
  public var value: String

  public init(
    namespace: HTMLAttributeNamespace? = nil,
    prefix: String? = nil,
    localName: String,
    value: String
  ) {
    self.namespace = namespace
    self.prefix = prefix
    self.localName = localName
    self.value = value
  }
}
