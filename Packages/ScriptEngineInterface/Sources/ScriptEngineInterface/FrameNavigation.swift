/// One navigation of an iframe's window, or of an auxiliary window's, which the engine hands
/// the page's ``FrameLoading``.
///
/// The page calls ``makeWindow()`` once it has the document to put in the window, and
/// ``finish()`` once that document has loaded, or failed to. A navigation the engine has
/// abandoned since (the iframe was removed, or navigated again) gives no window, and its
/// `finish()` does nothing.
@MainActor
public final class FrameNavigation {
  private let windowMaker: @MainActor () -> FrameWindow?
  private let finisher: @MainActor () -> Void

  /// Whether the iframe's sandboxing flags set the sandboxed origin browsing context flag (a
  /// `sandbox` attribute without `allow-same-origin`): the document then gets a new opaque
  /// origin, whatever its URL.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#sandboxed-origin-browsing-context-flag
  public let sandboxesOrigin: Bool

  /// The iframe's document, as the client of the navigation's request and the document a
  /// srcdoc document inherits its policy container from; nil when it has none.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#determining-navigation-params-policy-container
  public let client: ResourceClient?

  /// The destination of the navigation's request: "iframe" for an iframe's window, and
  /// "document" for a top-level one, an auxiliary window that `window.open()` opened.
  ///
  /// https://fetch.spec.whatwg.org/#concept-request-destination
  public let destination: String

  /// The referrer policy of the navigation's request, a Referrer Policy token: what a
  /// hyperlink's `noreferrer` or `referrerpolicy` attribute sets. Empty when nothing set one,
  /// so the request takes its client's.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#following-hyperlinks-2
  public let referrerPolicy: String

  /// The blob the navigation's `blob:` URL named when the engine parsed it, which the page
  /// puts on the request it makes, or nil: a URL whose blob was never made or was revoked
  /// names none.
  ///
  /// https://url.spec.whatwg.org/#concept-url-blob-entry
  public let blobURLEntry: ResourceBlob?

  /// What the navigation posts: its request is then a POST with this body and content type.
  /// Nil for every other navigation, whose request is a GET.
  ///
  /// https://html.spec.whatwg.org/multipage/browsing-the-web.html#document-state-resource
  public let post: POSTResource?

  public init(
    makeWindow: @escaping @MainActor () -> FrameWindow?,
    finish: @escaping @MainActor () -> Void,
    sandboxesOrigin: Bool = false,
    client: ResourceClient? = nil,
    destination: String = "iframe",
    referrerPolicy: String = "",
    blobURLEntry: ResourceBlob? = nil,
    post: POSTResource? = nil
  ) {
    windowMaker = makeWindow
    finisher = finish
    self.sandboxesOrigin = sandboxesOrigin
    self.client = client
    self.destination = destination
    self.referrerPolicy = referrerPolicy
    self.blobURLEntry = blobURLEntry
    self.post = post
  }

  /// The new window the document goes in, which replaces the iframe's current one, or nil
  /// when the navigation was abandoned. Its host holds no document yet.
  public func makeWindow() -> FrameWindow? { windowMaker() }

  /// Fires the iframe's `load`, as HTML's iframe load event steps do once its document has
  /// loaded.
  ///
  /// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#iframe-load-event-steps
  public func finish() { finisher() }
}
