/// Where an iframe's window gets the document its `src` or `srcdoc` names: the page, which
/// fetches it, parses it, and runs its scripts, as it does its own.
///
/// The engine decides when an iframe navigates (it is connected with a `src` or `srcdoc`, or
/// either is set while it is connected) and resolves its `src`; the page does the rest. Once
/// it has the document's response, it asks ``FrameNavigation/makeWindow()`` for the window
/// that will hold it, parses the document into that window's host with scripting enabled,
/// running its scripts in that window's realm, and then calls ``FrameNavigation/finish()``,
/// as a task of its event loop, which fires the iframe's `load`.
///
/// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#process-the-iframe-attributes
@MainActor
public protocol FrameLoading: AnyObject {
  /// Loads `source` into the window of the iframe `navigation` belongs to.
  func loadFrame(_ source: FrameSource, navigation: FrameNavigation)
}
