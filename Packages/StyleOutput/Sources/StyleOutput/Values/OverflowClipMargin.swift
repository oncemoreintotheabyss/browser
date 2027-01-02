/// The computed value of `overflow-clip-margin` on one side of a box: where
/// what overflows the box is cut off on that side.
///
/// [CSS Overflow 4, section 3.2](https://drafts.csswg.org/css-overflow-4/#overflow-clip-margin)
///
/// In JSON: `{ "box": "content-box", "offset": 10 }`.
public struct OverflowClipMargin: Sendable, Hashable, Codable {
  /// The box edge `offset` is measured from.
  public var box: BackgroundBox

  /// How far outside that edge content still shows, in CSS pixels. Negative
  /// inside it.
  public var offset: Double

  /// `0px`, the padding edge: the initial value.
  public static let zero = Self(box: .paddingBox, offset: 0)

  public init(box: BackgroundBox, offset: Double) {
    self.box = box
    self.offset = offset
  }
}
