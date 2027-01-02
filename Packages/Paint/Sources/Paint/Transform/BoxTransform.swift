import DisplayList
import Layout
import StyleOutput

/// The transform a box is painted in, from its `transform`, `scale`, and
/// `offset` properties.
///
/// [CSS Transforms 2, section 6](https://drafts.csswg.org/css-transforms-2/#ctm):
/// the matrix starts as the identity, is moved to the transform origin, then
/// multiplied by `translate`, `rotate`, `scale`, `offset`, and `transform`,
/// and moved back. The reference box is the border box, which
/// `transform-box: view-box`, its initial value, means for a CSS box.
struct BoxTransform {
  let style: ComputedStyle

  /// Whether a box has a transform at all, even one that changes nothing:
  /// "any value other than none for the transform property results in the
  /// creation of a stacking context", and so does any but `none` for
  /// `offset-path`. A non-atomic inline box is not a transformable element,
  /// nor is a table column.
  ///
  /// [CSS Transforms 1, section 2](https://drafts.csswg.org/css-transforms-1/#module-interactions)
  static func applies(to kind: BoxFragmentKind, style: ComputedStyle) -> Bool {
    kind != .inline
      && (!style.transform.isEmpty || style.scale != .none || style.offsetPath != .none)
  }

  /// The transform for a box at `borderBox`, whose containing block
  /// `container`'s element forms, in the coordinates both are in.
  func matrix(for borderBox: Rectangle, in container: ContainingBoxes) -> TransformMatrix {
    let origin = Self.origin(of: borderBox, style: style)
    var matrix = TransformMatrix.identity
    if case .factors(let horizontal, let vertical, _) = style.scale {
      matrix = TransformMatrix(m11: horizontal, m12: 0, m21: 0, m22: vertical, m41: 0, m42: 0)
        .about(origin)
    }
    if let offset = OffsetTransform(style: style, borderBox: borderBox, container: container).matrix
    {
      matrix = matrix.multiplied(by: offset)
    }
    let size = borderBox.size
    let functions = style.transform.reduce(TransformMatrix.identity) {
      $0.multiplied(
        by: $1.matrix(referenceWidth: size.width, referenceHeight: size.height))
    }
    return matrix.multiplied(by: functions.about(origin))
  }

  /// The point `transform-origin` names, "an offset from the top left corner
  /// of the reference box", in the coordinates `borderBox` is in. Its depth
  /// changes nothing in a 2D transform.
  ///
  /// [CSS Transforms 1, section 4](https://drafts.csswg.org/css-transforms-1/#transform-origin-property)
  static func origin(of borderBox: Rectangle, style: ComputedStyle) -> Point {
    let origin = style.transformOrigin
    return Point(
      x: borderBox.origin.x + origin.horizontal.resolved(against: borderBox.size.width),
      y: borderBox.origin.y + origin.vertical.resolved(against: borderBox.size.height))
  }
}
