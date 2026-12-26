import CoreGraphics
import DisplayList

/// Clips, transforms, and opacity groups: the commands that change how
/// later commands are drawn.
extension Painter {
  /// Applies a push or a pop. Drawing commands are ignored.
  func changeScope(_ command: Command) {
    switch command {
    case .popClip, .popOpacity, .popTransform: closeScope()
    case .pushClip(let rectangle): pushClip(rectangle)
    case .pushGlyphClip(let glyphRuns): pushClip(glyphRuns)
    case .pushOpacity(let opacity): pushOpacity(opacity)
    case .pushRoundedClip(let roundedRectangle): pushClip(roundedRectangle)
    case .pushTransform(let transform): pushTransform(transform)
    default: break
    }
  }

  /// Closes the innermost open scope, whatever kind of pop asked for it. A
  /// pop with nothing open does nothing.
  func closeScope() {
    guard let scope = openScopes.popLast() else { return }

    if scope == .opacityGroup {
      context.endTransparencyLayer()
    }
    context.restoreGState()
  }

  private func pushClip(_ rectangle: Rectangle) {
    context.saveGState()
    context.clip(to: CGRect(rectangle))
    openScopes.append(.graphicsState)
  }

  private func pushClip(_ roundedRectangle: RoundedRectangle) {
    context.saveGState()
    context.addPath(RoundedRectanglePath(roundedRectangle).path)
    context.clip()
    openScopes.append(.graphicsState)
  }

  private func pushTransform(_ transform: AffineTransform) {
    context.saveGState()
    context.concatenate(CGAffineTransform(transform))
    openScopes.append(.graphicsState)
  }

  private func pushOpacity(_ opacity: Double) {
    context.saveGState()
    context.setAlpha(min(max(opacity, 0), 1))
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    openScopes.append(.opacityGroup)
  }
}
