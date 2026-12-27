import DOM
import ScriptEngineInterface

/// The window of a page run through `WPTTestharness`: an 800 by 600 viewport, unscrolled, the
/// size `PageComputedStyle` styles the page at, so a script reading `innerWidth` or the root's
/// `clientWidth` sees the viewport its `vw` and `vh` are computed against.
@MainActor
final class PageWindowGeometry: WindowGeometryReading {
  func geometry(of document: NodeID) -> WindowGeometry {
    WindowGeometry(
      viewport: ViewportGeometry(width: 800, height: 600, scrollX: 0, scrollY: 0),
      frame: WindowFrame(left: 0, top: 0, width: 800, height: 600),
      screen: ScreenGeometry(
        width: 800, height: 600, availableWidth: 800, availableHeight: 600, colorDepth: 24),
      devicePixelRatio: 1)
  }
}
