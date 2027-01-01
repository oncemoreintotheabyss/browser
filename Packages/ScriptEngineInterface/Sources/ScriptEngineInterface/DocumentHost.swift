import DOM
import DocumentParser

/// The document a window realm's scripts read and change, and what an engine's DOM
/// bindings need from outside the DOM to do it: selectors, computed style, timers, the
/// page's Fetch, the parsers and encodings of URLs, URL patterns, forms, and MIME types,
/// the text encodings, base64, the page's cookies, its style declarations, the documents
/// of its iframes, the scripts its scripts insert, its image decoder, and its documents' base
/// URLs.
///
/// The page's ``DocumentTree`` is a value with one owner. While scripts can run, that owner
/// is the host, so that a binding called from a script reaches the same tree the page has.
/// Whoever holds the tree `inout` (the parser, while it is paused at a `</script>`) lends it
/// with ``lending(_:_:)`` for as long as a script runs.
///
/// A frame's window gets a host with the services of its parent's. Those whose answers depend
/// on the document's policy container (its Content Security Policy, above all) are `var`s: the
/// page replaces them on the host ``FrameNavigation/makeWindow()`` gives it, before it parses
/// the document, and the engine reads each one when it needs it.
@MainActor
public final class DocumentHost {
  /// The page's tree, while the host holds it.
  public var tree: DocumentTree

  /// The realm's `Document`: the node `document` names. Nil until the page has one.
  public var document: NodeID?

  /// How far `document` has loaded, which the page sets as it parses and loads it:
  /// `document.readyState`. A change fires `readystatechange`, except to `loading`, which a
  /// document is from before any script could listen, and while the parser holds the tree.
  ///
  /// https://html.spec.whatwg.org/multipage/dom.html#update-the-current-document-readiness
  public var readiness = DocumentReadiness.complete {
    didSet {
      guard readiness != oldValue, readiness != .loading else { return }
      loadEvents?.fireReadyStateChange()
    }
  }

  /// The referrer policy of `document`'s policy container, a Referrer Policy token, or the
  /// empty string for none: what the page set from the document's response and its
  /// `<meta name="referrer">`, or inherited for a srcdoc document.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#policy-container-referrer-policy
  public var referrerPolicy = ""

  /// `document`'s referrer: the URL of the document its navigation came from, as its request
  /// went out, or the empty string for none.
  ///
  /// https://html.spec.whatwg.org/multipage/dom.html#the-document's-referrer
  public var referrer = ""

  /// The origins of the documents `document` is framed in, its parent's first and the
  /// top-level one's last; none for a top-level document. The engine sets it as it makes a
  /// frame's window.
  ///
  /// https://html.spec.whatwg.org/multipage/nav-history-apis.html#concept-location-ancestor-origins-list
  public var ancestorOrigins: [DocumentOrigin] = []

  /// Parses the selectors that `querySelector()`, `matches()`, and `closest()` are given.
  public let selectors: any SelectorParsing

  /// Answers `getComputedStyle()`.
  public let computedStyle: any ComputedStyleReading

  /// Schedules the window's timers. Without one, the realm has no `setTimeout()` or
  /// `setInterval()`.
  public let timers: (any TimerScheduling)?

  /// The Fetch Standard's header rules. Without them, the realm has no `Headers` class.
  public let headerRules: (any FetchHeaderRules)?

  /// The URL parser. Without it, the realm has no `Request` class.
  public let urls: (any URLParsing)?

  /// The URL patterns. Without them, the realm has no `URLPattern` class.
  public let urlPatterns: (any URLPatternCompiling)?

  /// The page's Fetch. Without it, the realm has no `fetch()`: the engine asks whether there
  /// is one as it makes the realm, so the page may replace it later, but not add it.
  public var fetcher: (any ResourceFetching)?

  /// The form encodings. Without them, the realm has no `URLSearchParams` class, and its
  /// bodies cannot be forms.
  public let forms: (any FormEntryEncoding)?

  /// The MIME type parser. Without it, a body's `blob()` and `formData()` cannot read its
  /// type.
  public let mimeTypes: (any MIMETypeParsing)?

  /// The text encodings. Without them, the realm has no `TextDecoder` or `TextEncoder`
  /// class.
  public let encodings: (any TextEncodings)?

  /// Forgiving-base64. Without it, the window has no `atob()` or `btoa()`.
  public let base64: (any Base64Encoding)?

  /// The page's cookies, behind the Cookie Store API. Without them, the window has no
  /// `cookieStore`.
  public let cookieStore: (any CookieStoreAccess)?

  /// The page's cookies, as a document's `cookie` attribute reads and writes them. Without
  /// them, `document.cookie` reads "" and ignores writes.
  public let documentCookies: (any DocumentCookieAccess)?

  /// Parses and serializes style declarations. Without it, elements have no `style` and the
  /// realm has no `CSS.supports()`.
  public let styleDeclarations: (any StyleDeclarationParsing)?

  /// Loads the documents an iframe's `src` and `srcdoc` name. Without it, every iframe's
  /// window keeps its initial about:blank document.
  public var frames: (any FrameLoading)?

  /// Runs the `script` elements a script inserts. Without it, they never run and fire no
  /// events.
  public var scripts: (any ScriptElementLoading)?

  /// Decodes the images `img` elements fetch. Without it, an image loads for any answer
  /// but a network error, and has no natural size.
  public let images: (any ImageDecoding)?

  /// Answers a document's base URL. Without it, the engine resolves against the document's
  /// fallback base URL, and `base` elements are not read.
  public var baseURLs: (any DocumentBaseURLs)?

  /// Answers the document's Content Security Policy checks for Trusted Types. Without it,
  /// nothing requires trusted types and every policy may be created.
  public var trustedTypes: (any TrustedTypesEnforcement)?

  /// Answers how the document's Content Security Policies were delivered. Without it, no
  /// policy came in a header, so no element's nonce is hidden.
  public var policyDelivery: (any ContentSecurityPolicyDelivery)?

  /// Checks an event handler content attribute against the document's Content Security
  /// Policy. Without it, every handler's text is taken.
  public var eventHandlerAttributes: (any EventHandlerAttributeChecking)?

  /// Checks the document's inline styles against its Content Security Policy. Without it,
  /// every one applies, and `style` elements fire no events.
  public var inlineStyles: (any InlineStyleChecking)?

  /// Fires the Content Security Policy violations the page reports at the document. The
  /// engine whose bindings reach the page through this host sets it; it is held weakly, as
  /// those bindings hold the host.
  public weak var violationReporting: (any SecurityPolicyViolationReporting)?

  /// Fires the events of the `script` elements the parser inserted, which the page runs. The
  /// engine whose bindings reach the page through this host sets it; it is held weakly, as
  /// those bindings hold the host.
  public weak var scriptElementEvents: (any ScriptElementEvents)?

  /// Fires the events of the document's loading. The engine whose bindings reach the page
  /// through this host sets it; it is held weakly, as those bindings hold the host.
  public weak var loadEvents: (any DocumentLoadEvents)?

  /// Answers the [[CryptographicNonce]] of the document's elements, which nonce hiding keeps
  /// out of their `nonce` attributes. The engine whose bindings reach the page through this
  /// host sets it; it is held weakly, as those bindings hold the host.
  public weak var cryptographicNonces: (any CryptographicNonces)?

  /// Configures HTML sanitizers. Without it, the realm has no `Sanitizer` class.
  public let sanitizing: (any HTMLSanitizing)?

  /// Connects the realm's `WebSocket` objects. Without it, every connection fails.
  public var webSockets: (any WebSocketConnecting)?

  /// Answers the window's viewport, scroll position, frame, and screen. Without it, the
  /// engine has no geometry of the page's to read.
  public let windowGeometry: (any WindowGeometryReading)?

  public init(
    tree: DocumentTree = DocumentTree(),
    document: NodeID? = nil,
    selectors: any SelectorParsing,
    computedStyle: any ComputedStyleReading,
    timers: (any TimerScheduling)? = nil,
    headerRules: (any FetchHeaderRules)? = nil,
    urls: (any URLParsing)? = nil,
    urlPatterns: (any URLPatternCompiling)? = nil,
    fetcher: (any ResourceFetching)? = nil,
    forms: (any FormEntryEncoding)? = nil,
    mimeTypes: (any MIMETypeParsing)? = nil,
    encodings: (any TextEncodings)? = nil,
    base64: (any Base64Encoding)? = nil,
    cookieStore: (any CookieStoreAccess)? = nil,
    documentCookies: (any DocumentCookieAccess)? = nil,
    styleDeclarations: (any StyleDeclarationParsing)? = nil,
    frames: (any FrameLoading)? = nil,
    scripts: (any ScriptElementLoading)? = nil,
    images: (any ImageDecoding)? = nil,
    baseURLs: (any DocumentBaseURLs)? = nil,
    trustedTypes: (any TrustedTypesEnforcement)? = nil,
    policyDelivery: (any ContentSecurityPolicyDelivery)? = nil,
    eventHandlerAttributes: (any EventHandlerAttributeChecking)? = nil,
    inlineStyles: (any InlineStyleChecking)? = nil,
    sanitizing: (any HTMLSanitizing)? = nil,
    webSockets: (any WebSocketConnecting)? = nil,
    windowGeometry: (any WindowGeometryReading)? = nil
  ) {
    self.tree = tree
    self.document = document
    self.selectors = selectors
    self.computedStyle = computedStyle
    self.timers = timers
    self.headerRules = headerRules
    self.urls = urls
    self.urlPatterns = urlPatterns
    self.fetcher = fetcher
    self.forms = forms
    self.mimeTypes = mimeTypes
    self.encodings = encodings
    self.base64 = base64
    self.cookieStore = cookieStore
    self.documentCookies = documentCookies
    self.styleDeclarations = styleDeclarations
    self.frames = frames
    self.scripts = scripts
    self.images = images
    self.baseURLs = baseURLs
    self.trustedTypes = trustedTypes
    self.policyDelivery = policyDelivery
    self.eventHandlerAttributes = eventHandlerAttributes
    self.inlineStyles = inlineStyles
    self.sanitizing = sanitizing
    self.webSockets = webSockets
    self.windowGeometry = windowGeometry
  }

  /// Ends the document's loading, once everything it waits for has loaded: it is complete,
  /// then `load` fires. The host must hold the tree.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#the-end
  public func finishLoading() {
    readiness = .complete
    loadEvents?.fireLoad()
  }

  /// Runs `body` with `tree` held by the host, then gives it back with whatever `body`
  /// changed. The two trees are swapped rather than copied, so neither side copies the
  /// nodes when it next changes them; the host holds an empty tree outside `body`.
  public func lending<Result, Failure: Error>(
    _ tree: inout DocumentTree,
    _ body: () throws(Failure) -> Result
  ) throws(Failure) -> Result {
    swap(&self.tree, &tree)
    defer { swap(&self.tree, &tree) }
    return try body()
  }
}
