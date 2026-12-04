/// A request's initiator, with the Fetch standard's values as raw values, the same as
/// `Fetch.Initiator`'s.
///
/// https://fetch.spec.whatwg.org/#concept-request-initiator
public enum RequestInitiator: String, Sendable, Hashable, CaseIterable {
  case none = ""
  case download
  case imageset
  case manifest
  case prefetch
  case prerender
  case xslt
}
