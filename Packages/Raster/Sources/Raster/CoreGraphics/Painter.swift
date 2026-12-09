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

  /// What is left of the surface after the open transforms and clips, in
  /// the current coordinates, once asked for; forgotten when a scope opens
  /// or closes.
  private var visibleRectangle: CGRect?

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

  /// Draws one command, unless it is a drawing command wholly outside what
  /// the transforms and clips leave of the surface: a page drawn in bands
  /// skips everything off its band.
  private func draw(_ command: Command) {
    if let bounds = CommandBounds.bounds(of: command), !isVisible(bounds) {
      return
    }
    switch command {
    case .drawBorder(let border): draw(border)
    case .drawBoxShadow(let shadow): draw(shadow)
    case .drawTextShadow(let glyphRun, let shadow): draw(glyphRun, shadow: shadow)
    case .drawGlyphRun(let glyphRun): draw(glyphRun)
    case .drawImage(let image, let source, let destination):
      draw(image, source: source, destination: destination)
    case .fillGradient(let rectangle, let gradient): fill(rectangle, gradient: gradient)
    case .fillRectangle(let rectangle, let color): fill(rectangle, color: color)
    case .fillRoundedRectangle(let roundedRectangle, let color):
      fill(roundedRectangle, color: color)
    default:
      visibleRectangle = nil
      changeScope(command)
    }
  }

  /// Whether `bounds`, in the current coordinates, meets what the open
  /// transforms and clips leave of the surface. That rectangle is asked of
  /// CoreGraphics once per scope, not once per command.
  private func isVisible(_ bounds: CGRect) -> Bool {
    let visible = visibleRectangle ?? context.boundingBoxOfClipPath
    visibleRectangle = visible
    return visible.intersects(bounds)
  }
}
