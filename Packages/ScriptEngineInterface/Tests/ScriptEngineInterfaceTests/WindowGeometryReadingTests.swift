import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// A window that is always 1280 by 720 CSS pixels at twice the device's pixels, scrolled down
/// by `scrollY`, at the top left of a 1440 by 900 screen whose menu bar takes 25: enough for
/// an engine's tests to read every attribute.
@MainActor
final class FixedWindowGeometry: WindowGeometryReading {
  var scrollY = 0.0

  func geometry(of document: NodeID) -> WindowGeometry {
    WindowGeometry(
      viewport: ViewportGeometry(width: 1280, height: 720, scrollX: 0, scrollY: scrollY),
      frame: WindowFrame(left: 0, top: 25, width: 1280, height: 800),
      screen: ScreenGeometry(
        width: 1440, height: 900, availableWidth: 1440, availableHeight: 875, colorDepth: 24),
      devicePixelRatio: 2)
  }
}

/// Selectors that never parse: these tests do not match anything.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

@MainActor
@Suite struct WindowGeometryReadingTests {
  @Test func aHostHasWindowGeometryOnlyWhenThePageGivesIt() {
    let without = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      windowGeometry: FixedWindowGeometry())

    #expect(without.windowGeometry == nil)
    #expect(with.windowGeometry != nil)
  }

  @Test func eachReadIsTheGeometryAsItIsThen() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<p>text</p>")
    let geometry = FixedWindowGeometry()

    let before = geometry.geometry(of: document)
    geometry.scrollY = 300
    let after = geometry.geometry(of: document)

    #expect(before.viewport.scrollY == 0)
    #expect(after.viewport.scrollY == 300)
    #expect(after.screen.availableHeight == 875)
    #expect(after.devicePixelRatio == 2)
  }
}
