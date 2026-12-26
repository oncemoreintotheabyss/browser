/// One step of a ``DisplayList``.
///
/// Drawing commands paint over what earlier commands painted. The `push`
/// commands change how every later command is drawn until the matching
/// `pop`; pushes and pops nest like brackets, whatever their kinds.
///
/// All coordinates are CSS pixels in the coordinate system the enclosing
/// transforms establish: origin at the top-left, `y` growing downward.
public enum Command: Sendable, Hashable, Codable {
  /// Draws the border of a CSS box.
  indirect case drawBorder(border: Border)

  /// Draws a CSS box's shadow, without the box.
  indirect case drawBoxShadow(boxShadow: BoxShadow)

  /// Fills the outlines of positioned glyphs.
  indirect case drawGlyphRun(glyphRun: GlyphRun)

  /// Draws the part of an image inside `source` scaled to fill
  /// `destination`. `source` is in the image's own pixels, with its origin
  /// at the image's top-left corner.
  case drawImage(image: ImageIdentifier, source: Rectangle, destination: Rectangle)

  /// Draws the shadow a run of glyphs casts, without the glyphs.
  indirect case drawTextShadow(glyphRun: GlyphRun, shadow: TextShadow)

  /// Fills a rectangle with a gradient, in the same coordinates.
  indirect case fillGradient(rectangle: Rectangle, gradient: Gradient)

  /// Fills a rectangle with a color.
  case fillRectangle(rectangle: Rectangle, color: Color)

  /// Fills a rounded rectangle with a color.
  indirect case fillRoundedRectangle(roundedRectangle: RoundedRectangle, color: Color)

  /// Ends the innermost clip.
  case popClip

  /// Ends the innermost opacity group and blends it onto what is below.
  case popOpacity

  /// Ends the innermost transform.
  case popTransform

  /// Limits drawing to the inside of a rectangle, intersected with every
  /// enclosing clip.
  case pushClip(rectangle: Rectangle)

  /// Limits drawing to the inside of the glyphs' outlines, all the runs'
  /// together, intersected with every enclosing clip, until the matching
  /// ``popClip``: `background-clip: text`. The runs' colors are not used.
  /// A run whose font cannot be resolved adds nothing, so with none left
  /// nothing is drawn.
  case pushGlyphClip(glyphRuns: [GlyphRun])

  /// Starts a group: what is drawn until the matching ``popOpacity`` is
  /// drawn together off to one side, then blended onto what is below with
  /// this opacity, from 0 (invisible) to 1 (unchanged). Overlapping shapes
  /// inside the group do not show through each other.
  case pushOpacity(opacity: Double)

  /// Limits drawing to the inside of a rounded rectangle, intersected with
  /// every enclosing clip.
  indirect case pushRoundedClip(roundedRectangle: RoundedRectangle)

  /// Applies a transform to the coordinates of every command until the
  /// matching ``popTransform``, inside every enclosing transform: a point
  /// goes through this transform first, then the enclosing ones.
  case pushTransform(transform: AffineTransform)
}
