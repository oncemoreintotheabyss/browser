extension URLPattern {
  /// The name of one of a pattern's components, as the proposed
  /// `compareComponent()` and `generate()` take it (the `URLPatternComponent`
  /// enum of Chromium's IDL).
  public enum Component: String, Sendable, Hashable, CaseIterable {
    case hash
    case hostname
    case password
    case pathname
    case port
    case `protocol`
    case search
    case username
  }

  /// The compiled component `component` names.
  func compiled(_ component: Component) -> URLPatternComponent {
    switch component {
    case .hash: hashComponent
    case .hostname: hostnameComponent
    case .password: passwordComponent
    case .pathname: pathnameComponent
    case .port: portComponent
    case .protocol: protocolComponent
    case .search: searchComponent
    case .username: usernameComponent
    }
  }
}
