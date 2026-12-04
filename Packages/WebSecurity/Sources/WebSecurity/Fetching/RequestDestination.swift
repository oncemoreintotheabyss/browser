/// A request's destination, with the Fetch standard's values as raw values, the same as
/// `Fetch.Destination`'s: Fetch converts with `RequestDestination(rawValue:)`.
///
/// https://fetch.spec.whatwg.org/#concept-request-destination
public enum RequestDestination: String, Sendable, Hashable, CaseIterable {
  case none = ""
  case audio, audioworklet, document, embed, font, frame, iframe, image, json, manifest, object
  case paintworklet, report, script, serviceworker, sharedworker, style, text, track, video
  case webidentity, worker, xslt

  /// "audioworklet", "paintworklet", "script", "serviceworker", "sharedworker", or "worker".
  ///
  /// https://fetch.spec.whatwg.org/#request-destination-script-like
  public var isScriptLike: Bool {
    switch self {
    case .audioworklet, .paintworklet, .script, .serviceworker, .sharedworker, .worker: true
    default: false
    }
  }
}
