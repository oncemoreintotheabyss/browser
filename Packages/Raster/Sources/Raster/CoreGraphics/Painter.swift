import CoreGraphics
import CoreText
import DisplayList

/// Draws display list commands into one CoreGraphics context.
///
/// The context's coordinate system is already the display list's when a
/// painter gets it: CSS pixels, origin top-left, `y` down. A painter is used
/// for one render and thrown away; each kind of command is drawn in its own
/// extension.
final class Painter {
  /// What a push command opened and a pop must close.
  enum Scope {
    /// A saved graphics state: a clip or a transform.
    case graphicsState

    /// A saved graphics state with a transparency layer inside it.
    case opacityGroup
  }

  let context: CGContext
  let resources: RasterResources
  var openScopes: [Scope] = []
  var resolvedFonts: [Font: CTFont?] = [:]

  init(context: CGContext, resources: RasterResources) {
    self.context = context
    self.resources = resources
  }

  /// Draws every command in order, then closes whatever the list left open.
  func draw(_ displayList: DisplayList) {
    for command in displayList.commands {
      draw(command)
    }
    while !openScopes.isEmpty {
      closeScope()
    }
  }

  private func draw(_ command: Command) {
    switch command {
    case .drawBorder(let border): draw(border)
    case .drawGlyphRun(let glyphRun): draw(glyphRun)
    case .drawImage(let image, let source, let destination):
      draw(image, source: source, destination: destination)
    case .fillRectangle(let rectangle, let color): fill(rectangle, color: color)
    case .fillRoundedRectangle(let roundedRectangle, let color):
      fill(roundedRectangle, color: color)
    default: changeScope(command)
    }
  }
}
