import Infra

/// The namespaces the web platform gives names to, forwarding to Infra's, which this package
/// uses itself. Kept for the packages that reach them through DOM until they use Infra's.
///
/// A namespace is a plain string everywhere in this package; null is `nil`.
public enum Namespace {
  public static let html = String.htmlNamespace
  public static let mathML = String.mathMLNamespace
  public static let svg = String.svgNamespace
  public static let xlink = String.xlinkNamespace
  public static let xml = String.xmlNamespace
  public static let xmlns = String.xmlnsNamespace
}
