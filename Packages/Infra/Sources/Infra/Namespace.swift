/// Infra's namespaces: the URLs DOM, HTML parsing, and serialization give names to.
///
/// A namespace is a plain string; null is `nil` at the use site.
///
/// https://infra.spec.whatwg.org/#namespaces
public enum Namespace {
  /// The HTML namespace.
  public static let html = "http://www.w3.org/1999/xhtml"

  /// The MathML namespace.
  public static let mathML = "http://www.w3.org/1998/Math/MathML"

  /// The SVG namespace.
  public static let svg = "http://www.w3.org/2000/svg"

  /// The XLink namespace.
  public static let xlink = "http://www.w3.org/1999/xlink"

  /// The XML namespace.
  public static let xml = "http://www.w3.org/XML/1998/namespace"

  /// The XMLNS namespace.
  public static let xmlns = "http://www.w3.org/2000/xmlns/"
}
