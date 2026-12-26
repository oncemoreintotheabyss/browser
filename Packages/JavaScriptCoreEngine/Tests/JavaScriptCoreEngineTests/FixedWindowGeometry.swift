import DOM
import ScriptEngineInterface

/// A window 1280 by 720 CSS pixels, scrolled down 300, at twice the device's pixels, 25 below
/// the top of a 1440 by 900 screen whose menu bar takes 25: the page's geometry, faked, since
/// nothing lays out a page for these tests.
@MainActor
final class FixedWindowGeometry: WindowGeometryReading {
  func geometry(of document: NodeID) -> WindowGeometry {
    WindowGeometry(
      viewport: ViewportGeometry(width: 1280, height: 720, scrollX: 0, scrollY: 300),
      frame: WindowFrame(left: 0, top: 25, width: 1280, height: 800),
      screen: ScreenGeometry(
        width: 1440, height: 900, availableWidth: 1440, availableHeight: 875, colorDepth: 24),
      devicePixelRatio: 2)
  }
}
