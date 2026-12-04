import WebURL

/// HTML's "secure context", for the environment of a document, a worker, or a worklet.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#secure-context
public enum SecureContext {
  /// What kind of global the environment has, which decides how it is judged.
  public enum Global: Sendable, Hashable {
    /// A document (or a reserved environment for one): judged by its top-level creation URL.
    case window
    /// A worker: as secure as its first owner's environment.
    case worker(ownerIsSecureContext: Bool)
    /// A worklet: always, as worklets can only be created in secure contexts.
    case worklet
  }

  /// Is the environment a secure context? A top-level creation URL with the `data` scheme
  /// never is, though a `data:` URL is potentially trustworthy.
  public static func isSecureContext(
    _ global: Global,
    topLevelCreationURL: WebURL,
    trustworthiness: Trustworthiness = .standard
  ) -> Bool {
    switch global {
    case .worker(let ownerIsSecureContext):
      return ownerIsSecureContext
    case .worklet:
      return true
    case .window:
      guard topLevelCreationURL.scheme != "data" else { return false }

      return trustworthiness.isPotentiallyTrustworthy(topLevelCreationURL)
    }
  }
}
