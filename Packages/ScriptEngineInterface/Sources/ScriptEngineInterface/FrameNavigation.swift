/// One navigation of an iframe's window, which the engine hands the page's ``FrameLoading``.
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

  public init(
    makeWindow: @escaping @MainActor () -> FrameWindow?,
    finish: @escaping @MainActor () -> Void,
    sandboxesOrigin: Bool = false
  ) {
    windowMaker = makeWindow
    finisher = finish
    self.sandboxesOrigin = sandboxesOrigin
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
