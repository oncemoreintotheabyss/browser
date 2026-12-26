import Infra
import MIMESniffing
import WebURL

/// A response, the result of fetch. A network error is a response of type `error`; a filtered
/// response (types `basic`, `cors`, `opaque`, `opaqueredirect`) keeps the full response it
/// limits the view of as `internalResponse`.
///
/// https://fetch.spec.whatwg.org/#concept-response
public struct Response: Sendable {
  public var type: ResponseType = .default

  /// The URL list: the request's URL and every URL a redirect led to. Empty for a network
  /// error and an opaque filtered response.
  public var urlList: [WebURL] = []

  public var status = 200
  public var statusMessage = ""
  public var headerList = HeaderList()
  public var body: ResponseBody?

  /// The CORS-exposed header-name list: the names a CORS filtered response shows beyond the
  /// CORS-safelisted ones, from `Access-Control-Expose-Headers` (main fetch step 14).
  ///
  /// https://fetch.spec.whatwg.org/#concept-response-cors-exposed-header-name-list
  public var corsExposedHeaderNames: [String] = []

  /// Whether the request this answers was sent with credentials (cookies).
  ///
  /// https://fetch.spec.whatwg.org/#response-request-includes-credentials
  public var requestIncludesCredentials = false

  /// For a network error, its kind and a message for people. Not in the standard, which gives
  /// callers no reason; never show it to a page.
  public var networkError: NetworkError?

  /// For a WebSocket request, the connection the handshake opened.
  ///
  /// https://websockets.spec.whatwg.org/#concept-websocket-establish
  var webSocketChannel: WebSocketChannel?

  private var internalStorage: InternalResponse?

  public init(
    status: Int = 200,
    statusMessage: String = "",
    headerList: HeaderList = HeaderList(),
    body: ResponseBody? = nil
  ) {
    self.status = status
    self.statusMessage = statusMessage
    self.headerList = headerList
    self.body = body
  }

  /// A network error: type `error`, status 0, no headers, no body.
  ///
  /// https://fetch.spec.whatwg.org/#concept-network-error
  public static func networkError(_ error: NetworkError) -> Response {
    var response = Response(status: 0)
    response.type = .error
    response.networkError = error
    return response
  }

  /// A network error the standard's own rules call for.
  static func networkError(_ message: String) -> Response {
    networkError(NetworkError(.blocked, message))
  }

  public var isNetworkError: Bool { type == .error }

  /// The last URL in the URL list, or `nil` when it is empty.
  ///
  /// https://fetch.spec.whatwg.org/#concept-response-url
  public var url: WebURL? { urlList.last }

  /// The response a filtered response limits the view of; `nil` for one that is not filtered.
  ///
  /// https://fetch.spec.whatwg.org/#concept-internal-response
  public var internalResponse: Response? { internalStorage?.response }

  /// The response itself, or the response it filters.
  var unfiltered: Response { internalResponse ?? self }

  /// The `Content-Type` headers' values, combined as "get" does: what "extract a MIME type"
  /// reads.
  public var contentType: String? { headerList.get("Content-Type") }

  /// "Extract a MIME type" from the header list; `nil` for failure.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-extract-mime-type
  public var mimeType: MIMEType? { contentType.flatMap(MIMEType.extract(fromContentType:)) }

  /// "Determine nosniff": whether the first `X-Content-Type-Options` value is `nosniff`.
  ///
  /// https://fetch.spec.whatwg.org/#determine-nosniff
  public var isNoSniff: Bool {
    guard let first = headerList.getDecodeAndSplit("X-Content-Type-Options")?.first else {
      return false
    }
    return first.asciiLowercased() == "nosniff"
  }

  /// A filtered response of `type` over `response`, with the fields that type hides cleared.
  init(filtering response: Response, as type: ResponseType) {
    let unfiltered = response.unfiltered
    self = unfiltered
    self.type = type
    internalStorage = InternalResponse(response: unfiltered)
    switch type {
    case .basic:
      headerList = HeaderList(
        unfiltered.headerList.filter { !Header.isForbiddenResponseName($0.name) })
    case .cors:
      let exposed = unfiltered.corsExposedHeaderNames
      headerList = HeaderList(
        unfiltered.headerList.filter {
          Header.isCORSSafelistedResponseName($0.name, exposed: exposed)
        })
    case .opaque, .opaqueRedirect:
      if type == .opaque { urlList = [] }
      status = 0
      statusMessage = ""
      headerList = HeaderList()
      body = nil
    case .default, .error:
      break
    }
  }
}

/// https://fetch.spec.whatwg.org/#concept-response-type
public enum ResponseType: String, Sendable, Hashable {
  case basic
  case cors
  case `default`
  case error
  case opaque
  case opaqueRedirect = "opaqueredirect"
}

/// The response a filtered response wraps. A class only so `Response` can hold one.
private final class InternalResponse: Sendable {
  let response: Response

  init(response: Response) {
    self.response = response
  }
}
