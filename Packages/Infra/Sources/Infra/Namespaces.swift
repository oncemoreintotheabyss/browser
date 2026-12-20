/// Infra's namespaces: the URLs DOM, HTML parsing, and serialization give names to.
///
/// A namespace is a plain string; null is `nil` at the use site.
///
/// https://infra.spec.whatwg.org/#namespaces
extension String {
  /// The HTML namespace.
  public static let htmlNamespace = "http://www.w3.org/1999/xhtml"

  /// The MathML namespace.
  public static let mathMLNamespace = "http://www.w3.org/1998/Math/MathML"

  /// The SVG namespace.
  public static let svgNamespace = "http://www.w3.org/2000/svg"

  /// The XLink namespace.
  public static let xlinkNamespace = "http://www.w3.org/1999/xlink"

  /// The XML namespace.
  public static let xmlNamespace = "http://www.w3.org/XML/1998/namespace"

  /// The XMLNS namespace.
  public static let xmlnsNamespace = "http://www.w3.org/2000/xmlns/"
}
