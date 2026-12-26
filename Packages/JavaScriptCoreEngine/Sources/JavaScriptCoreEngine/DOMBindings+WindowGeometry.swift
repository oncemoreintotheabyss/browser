import DOM

/// Native functions behind the window's geometry (`Bindings/WindowGeometry.js`): the page's
/// ``WindowGeometryReading`` answers it on each read, and without one there is none.
///
/// https://drafts.csswg.org/cssom-view/#extensions-to-the-window-interface
extension DOMBindings {
  func installWindowGeometryFunctions() {
    // `windowGeometry()`: the viewport's width, height, scrollX, and scrollY; the window
    // frame's left, top, width, and height; the screen's width, height, available width,
    // available height, and color depth; and the device pixel ratio. Nothing without the seam.
    define("windowGeometry") { [unowned self] _ in
      guard let reading = self.host.windowGeometry, let document = self.host.document else {
        return .numbers([])
      }
      let geometry = reading.geometry(of: document)
      let viewport = geometry.viewport
      let frame = geometry.frame
      let screen = geometry.screen
      return .numbers([
        viewport.width, viewport.height, viewport.scrollX, viewport.scrollY,
        frame.left, frame.top, frame.width, frame.height,
        screen.width, screen.height, screen.availableWidth, screen.availableHeight,
        Double(screen.colorDepth), geometry.devicePixelRatio,
      ])
    }
    // `windowOrigin()`: the origin of the window's document, serialized.
    define("windowOrigin") { [unowned self] _ in
      .string(self.host.document.map { self.host.tree.dom.origin(of: $0).serialized } ?? "null")
    }
  }
}
