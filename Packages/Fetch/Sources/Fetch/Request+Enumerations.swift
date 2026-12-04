import WebURL

// The enumerated fields of a request, with the standard's values as raw values.
// https://fetch.spec.whatwg.org/#requests

/// https://fetch.spec.whatwg.org/#concept-request-mode
public enum RequestMode: String, Sendable, Hashable {
  case cors
  case navigate
  case noCORS = "no-cors"
  case sameOrigin = "same-origin"
  case webSocket = "websocket"
  case webTransport = "webtransport"
}

/// https://fetch.spec.whatwg.org/#concept-request-credentials-mode
public enum CredentialsMode: String, Sendable, Hashable {
  case include
  case omit
  case sameOrigin = "same-origin"
}

/// https://fetch.spec.whatwg.org/#concept-request-redirect-mode
public enum RedirectMode: String, Sendable, Hashable {
  case error
  case follow
  case manual
}

/// https://fetch.spec.whatwg.org/#concept-request-cache-mode
public enum CacheMode: String, Sendable, Hashable {
  case `default`
  case forceCache = "force-cache"
  case noCache = "no-cache"
  case noStore = "no-store"
  case onlyIfCached = "only-if-cached"
  case reload
}

/// https://fetch.spec.whatwg.org/#request-service-workers-mode
public enum ServiceWorkersMode: String, Sendable, Hashable {
  case all
  case none
}

/// https://fetch.spec.whatwg.org/#concept-request-response-tainting
public enum ResponseTainting: String, Sendable, Hashable {
  case basic
  case cors
  case opaque
}

/// https://fetch.spec.whatwg.org/#concept-request-initiator
public enum Initiator: String, Sendable, Hashable {
  case none = ""
  case download
  case imageset
  case manifest
  case prefetch
  case prerender
  case xslt
}

/// https://fetch.spec.whatwg.org/#concept-request-destination
public enum Destination: String, Sendable, Hashable {
  case none = ""
  case audio, audioworklet, document, embed, font, frame, iframe, image, json, manifest, object
  case paintworklet, report, script, serviceworker, sharedworker, style, text, track, video
  case webidentity, worker, xslt

  /// "audioworklet", "paintworklet", "script", "serviceworker", "sharedworker", or "worker".
  ///
  /// https://fetch.spec.whatwg.org/#request-destination-script-like
  public var isScriptLike: Bool { Self.scriptLike.contains(self) }

  /// The destination of a navigation request.
  ///
  /// https://fetch.spec.whatwg.org/#navigation-request
  public var isNavigation: Bool { Self.navigation.contains(self) }

  private static let scriptLike: Set<Destination> = [
    .audioworklet, .paintworklet, .script, .serviceworker, .sharedworker, .worker,
  ]

  private static let navigation: Set<Destination> = [.document, .embed, .frame, .iframe, .object]
}

/// A request's referrer: none, the client's, or a URL.
///
/// https://fetch.spec.whatwg.org/#concept-request-referrer
public enum Referrer: Sendable, Hashable {
  case client
  case noReferrer
  case url(WebURL)
}

/// A request's origin: the client's, or an origin.
///
/// https://fetch.spec.whatwg.org/#concept-request-origin
public enum RequestOrigin: Sendable {
  case client
  case origin(WebURL.Origin)
}
