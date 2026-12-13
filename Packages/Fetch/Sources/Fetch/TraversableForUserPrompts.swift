/// A request's traversable for user prompts: where it may ask the user for credentials.
///
/// https://fetch.spec.whatwg.org/#concept-request-window
public enum TraversableForUserPrompts: Sendable, Hashable {
  /// The request's client's navigable, when the client is a window's; otherwise none.
  case client
  /// Nowhere: a 401 is the response.
  case noTraversable
  /// A navigable, such as the one a navigation loads into.
  case traversable
}

extension Request {
  /// Whether a 401 may prompt the user: the traversable for user prompts, with "client"
  /// resolved as fetch's step 4 does.
  var canPromptUser: Bool {
    switch traversableForUserPrompts {
    case .client: client?.isWindow == true
    case .noTraversable: false
    case .traversable: true
    }
  }
}
