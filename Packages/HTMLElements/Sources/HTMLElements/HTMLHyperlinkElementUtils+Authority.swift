import DOM
import WebURL

extension HTMLHyperlinkElementUtils {
  /// The scheme and `:`, or `:` alone without a URL.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-protocol
  public func `protocol`(in tree: DOMTree) -> String {
    url(in: tree)?.attributes.protocol ?? ":"
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-protocol
  public func setProtocol(_ value: String, in tree: inout DOMTree) {
    change(in: &tree) { $0.protocol = value }
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-username
  public func username(in tree: DOMTree) -> String {
    url(in: tree)?.attributes.username ?? ""
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-username
  public func setUsername(_ value: String, in tree: inout DOMTree) {
    change(in: &tree, unless: \.cannotHaveUsernamePasswordPort) { $0.username = value }
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-password
  public func password(in tree: DOMTree) -> String {
    url(in: tree)?.attributes.password ?? ""
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-password
  public func setPassword(_ value: String, in tree: inout DOMTree) {
    change(in: &tree, unless: \.cannotHaveUsernamePasswordPort) { $0.password = value }
  }

  /// The host and, when there is one, `:` and the port.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-host
  public func host(in tree: DOMTree) -> String {
    url(in: tree)?.attributes.host ?? ""
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-host
  public func setHost(_ value: String, in tree: inout DOMTree) {
    change(in: &tree, unless: \.hasOpaquePath) { $0.host = value }
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-hostname
  public func hostname(in tree: DOMTree) -> String {
    url(in: tree)?.attributes.hostname ?? ""
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-hostname
  public func setHostname(_ value: String, in tree: inout DOMTree) {
    change(in: &tree, unless: \.hasOpaquePath) { $0.hostname = value }
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-port
  public func port(in tree: DOMTree) -> String {
    url(in: tree)?.attributes.port ?? ""
  }

  /// https://html.spec.whatwg.org/multipage/links.html#dom-hyperlink-port
  public func setPort(_ value: String, in tree: inout DOMTree) {
    change(in: &tree, unless: \.cannotHaveUsernamePasswordPort) { $0.port = value }
  }
}
