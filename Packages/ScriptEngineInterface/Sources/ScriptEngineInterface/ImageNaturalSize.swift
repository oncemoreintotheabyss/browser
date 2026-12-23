/// An image's natural width and height, in CSS pixels.
///
/// https://html.spec.whatwg.org/multipage/images.html#img-available
public struct ImageNaturalSize: Equatable, Sendable {
  public var width: Int
  public var height: Int

  public init(width: Int, height: Int) {
    self.width = width
    self.height = height
  }
}
