import DisplayList
import Layout
import StyleOutput

/// The transform a box is painted in, from its `transform` and `scale`.
///
/// [CSS Transforms 2, section 6](https://drafts.csswg.org/css-transforms-2/#ctm):
/// the matrix starts as the identity, is moved to the transform origin, then
/// multiplied by `translate`, `rotate`, `scale`, `offset`, and `transform`,
/// and moved back. The reference box is the border box, which
/// `transform-box: view-box`, its initial value, means for a CSS box, and
/// the origin its center, `transform-origin`'s initial value.
struct BoxTransform {
  let style: ComputedStyle

  /// Whether a box has a transform at all, even one that changes nothing:
  /// "any value other than none for the transform property results in the
  /// creation of a stacking context". A non-atomic inline box is not a
  /// transformable element, nor is a table column.
  ///
  /// [CSS Transforms 1, section 2](https://drafts.csswg.org/css-transforms-1/#module-interactions)
  static func applies(to kind: BoxFragmentKind, style: ComputedStyle) -> Bool {
    kind != .inline && (!style.transform.isEmpty || style.scale != .none)
  }

  /// The transform for a box at `borderBox`, in the same coordinates.
  func matrix(for borderBox: Rectangle) -> TransformMatrix {
    let size = borderBox.size
    let center = Point(
      x: borderBox.origin.x + size.width / 2, y: borderBox.origin.y + size.height / 2)
    var matrix = TransformMatrix.translation(across: center.x, down: center.y)
    if case .factors(let horizontal, let vertical, _) = style.scale {
      matrix = matrix.multiplied(
        by: TransformMatrix(m11: horizontal, m12: 0, m21: 0, m22: vertical, m41: 0, m42: 0))
    }
    for function in style.transform {
      matrix = matrix.multiplied(
        by: function.matrix(referenceWidth: size.width, referenceHeight: size.height))
    }
    return matrix.multiplied(by: .translation(across: -center.x, down: -center.y))
  }
}
