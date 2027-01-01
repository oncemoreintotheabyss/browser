import DOM
import Fetch
import ScriptEngineInterface
import WebURL

/// Turns what a page's script asks for into Fetch's request.
struct PageRequests: Sendable {
  /// The page, with its policies.
  let client: RequestClient
  let translation: PageURLTranslation

  /// The request, or nil when its URL does not parse.
  func request(for resource: ResourceRequest) -> Request? {
    guard let url = WebURL(resource.url) else { return nil }
    if isBrowsersNavigation(resource) { return .navigation(to: translation.outgoing(url)) }
    var request = Request(url: translation.outgoing(url))
    request.method = Method(resource.method)
    request.headerList = HeaderList(resource.headers.map { Header(name: $0.name, value: $0.value) })
    request.body = resource.body
    request.mode = RequestMode(rawValue: resource.mode) ?? .cors
    request.credentialsMode = CredentialsMode(rawValue: resource.credentials) ?? .sameOrigin
    request.cacheMode = CacheMode(rawValue: resource.cache) ?? .default
    request.redirectMode = RedirectMode(rawValue: resource.redirect) ?? .follow
    request.referrer = referrer(resource.referrer)
    request.referrerPolicy = ReferrerPolicy(rawValue: resource.referrerPolicy) ?? .none
    request.integrityMetadata = resource.integrity
    request.usesCORSPreflight = resource.usesCORSPreflight
    request.usesURLCredentials = resource.usesURLCredentials
    request.blobURLEntry = resource.blobURLEntry.map {
      BlobURLEntry(bytes: $0.bytes, type: $0.type)
    }
    request.origin = .origin(origin(resource.origin))
    request.initiator = Initiator(rawValue: resource.initiator) ?? .none
    request.destination = Destination(rawValue: resource.destination) ?? .none
    request.client = requestClient(for: resource.client, origin: request.origin)
    request.isUnsafeRequest = resource.isUnsafeRequest
    return request
  }

  /// Whether the request is for the page's own document, opened from outside any page, as from
  /// the address bar: a top-level navigation that no document asked for. A popup's names the
  /// document that opened it.
  private func isBrowsersNavigation(_ resource: ResourceRequest) -> Bool {
    resource.client == nil && resource.mode == "navigate" && resource.destination == "document"
  }

  /// The request's client: the page, for a request from the page's own document or one that
  /// names no document; for one from an iframe's or a popup's document, that document, with its URL,
  /// origin, referrer policy, and ancestors, and the page's other policies.
  private func requestClient(for document: ResourceClient?, origin: RequestOrigin)
    -> RequestClient
  {
    guard let document, let url = WebURL(document.url).map(translation.outgoing),
      url != client.creationURL || !document.ancestorOrigins.isEmpty
    else { return client }
    var frame = client
    frame.creationURL = url
    if case .origin(let documentOrigin) = origin { frame.origin = documentOrigin }
    frame.setAncestorOrigins(document.ancestorOrigins.map(self.origin))
    frame.srcdocAncestorURL = document.srcdocAncestorURL.flatMap { WebURL($0) }
      .map(translation.outgoing)
    frame.referrerPolicy = ReferrerPolicy(rawValue: document.referrerPolicy) ?? .none
    return frame
  }

  /// The origin a request goes out from: that of the document that made it, an iframe's own,
  /// or the page's when it names none.
  private func origin(_ documentOrigin: DocumentOrigin?) -> WebURL.Origin {
    switch documentOrigin {
    case nil: client.origin
    case .opaque: .opaque
    case .tuple(let serialized):
      WebURL(serialized).map { translation.outgoing($0).origin } ?? .opaque
    }
  }

  private func referrer(_ referrer: String) -> Referrer {
    switch referrer {
    case "client": .client
    case "no-referrer": .noReferrer
    default: WebURL(referrer).map { .url(translation.outgoing($0)) } ?? .client
    }
  }
}
